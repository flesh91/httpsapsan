//! WebSocket relay that records frames in both directions.

use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};

use crate::api::model::WsMessage;
use crate::engine::ENGINE;
use crate::store::now_ms;

const MAX_MESSAGE: usize = 1024 * 1024;

pub async fn relay<C, U>(client: C, upstream: U, id: i64)
where
    C: AsyncRead + AsyncWrite + Unpin + Send + 'static,
    U: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let (cr, cw) = tokio::io::split(client);
    let (ur, uw) = tokio::io::split(upstream);
    let a = tokio::spawn(pump(cr, uw, id, true));
    let b = tokio::spawn(pump(ur, cw, id, false));
    let _ = tokio::join!(a, b);
}

async fn pump<R, W>(mut from: R, mut to: W, id: i64, from_client: bool)
where
    R: AsyncRead + Unpin,
    W: AsyncWrite + Unpin,
{
    let mut parser = Parser::default();
    let mut buf = vec![0u8; 32 * 1024];
    loop {
        let n = match from.read(&mut buf).await {
            Ok(0) | Err(_) => break,
            Ok(n) => n,
        };
        if to.write_all(&buf[..n]).await.is_err() {
            break;
        }
        for msg in parser.feed(&buf[..n], from_client) {
            ENGINE.store.push_ws(id, msg);
        }
        let len = n as i64;
        ENGINE.store.update(id, |r| {
            if from_client {
                r.detail.summary.request_size += len;
            } else {
                r.detail.summary.response_size += len;
            }
        });
    }
    let _ = to.shutdown().await;
}

#[derive(Default)]
pub struct Parser {
    buf: Vec<u8>,
    fragments: Vec<u8>,
    fragment_kind: Option<&'static str>,
    broken: bool,
}

impl Parser {
    pub fn feed(&mut self, data: &[u8], from_client: bool) -> Vec<WsMessage> {
        let mut out = Vec::new();
        if self.broken {
            return out;
        }
        self.buf.extend_from_slice(data);
        loop {
            let Some((header_len, payload_len, fin, opcode, mask)) = self.header() else { break };
            if payload_len > 64 * 1024 * 1024 {
                self.broken = true;
                break;
            }
            let total = header_len + payload_len;
            if self.buf.len() < total {
                break;
            }
            let mut payload = self.buf[header_len..total].to_vec();
            if let Some(key) = mask {
                for (i, b) in payload.iter_mut().enumerate() {
                    *b ^= key[i % 4];
                }
            }
            self.buf.drain(..total);
            let kind = match opcode {
                0x0 => None,
                0x1 => Some("text"),
                0x2 => Some("binary"),
                0x8 => Some("close"),
                0x9 => Some("ping"),
                0xA => Some("pong"),
                _ => Some("binary"),
            };
            if opcode == 0x0 || (!fin && opcode < 0x8) {
                if let Some(k) = kind {
                    self.fragment_kind = Some(k);
                    self.fragments.clear();
                }
                if self.fragments.len() < MAX_MESSAGE {
                    self.fragments.extend_from_slice(&payload);
                }
                if fin {
                    out.push(WsMessage {
                        time_ms: now_ms(),
                        from_client,
                        kind: self.fragment_kind.take().unwrap_or("binary").into(),
                        payload: std::mem::take(&mut self.fragments),
                    });
                }
                continue;
            }
            payload.truncate(MAX_MESSAGE);
            out.push(WsMessage {
                time_ms: now_ms(),
                from_client,
                kind: kind.unwrap_or("binary").into(),
                payload,
            });
        }
        out
    }

    fn header(&self) -> Option<(usize, usize, bool, u8, Option<[u8; 4]>)> {
        let b = &self.buf;
        if b.len() < 2 {
            return None;
        }
        let fin = b[0] & 0x80 != 0;
        let opcode = b[0] & 0x0F;
        let masked = b[1] & 0x80 != 0;
        let mut len = (b[1] & 0x7F) as usize;
        let mut pos = 2;
        if len == 126 {
            if b.len() < 4 {
                return None;
            }
            len = u16::from_be_bytes([b[2], b[3]]) as usize;
            pos = 4;
        } else if len == 127 {
            if b.len() < 10 {
                return None;
            }
            len = u64::from_be_bytes(b[2..10].try_into().ok()?) as usize;
            pos = 10;
        }
        let mask = if masked {
            if b.len() < pos + 4 {
                return None;
            }
            let m = [b[pos], b[pos + 1], b[pos + 2], b[pos + 3]];
            pos += 4;
            Some(m)
        } else {
            None
        };
        Some((pos, len, fin, opcode, mask))
    }
}

#[cfg(test)]
mod tests {
    use super::Parser;

    #[test]
    fn masked_text_and_split_frames() {
        let key = [1u8, 2, 3, 4];
        let text = b"hello";
        let mut frame = vec![0x81, 0x80 | text.len() as u8];
        frame.extend_from_slice(&key);
        frame.extend(text.iter().enumerate().map(|(i, b)| b ^ key[i % 4]));
        let mut p = Parser::default();
        assert!(p.feed(&frame[..3], true).is_empty());
        let msgs = p.feed(&frame[3..], true);
        assert_eq!(msgs.len(), 1);
        assert_eq!(msgs[0].payload, b"hello");
        assert_eq!(msgs[0].kind, "text");
    }
}

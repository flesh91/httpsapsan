//! A stream that first replays bytes already read from it.

use std::io;
use std::pin::Pin;
use std::task::{Context, Poll};

use tokio::io::{AsyncRead, AsyncWrite, ReadBuf};

pub struct Prefixed<S> {
    prefix: Vec<u8>,
    pos: usize,
    inner: S,
}

impl<S> Prefixed<S> {
    pub fn new(prefix: Vec<u8>, inner: S) -> Self {
        Self { prefix, pos: 0, inner }
    }
}

impl<S: AsyncRead + Unpin> Prefixed<S> {
    /// Whether the other side has closed the stream by now; does not wait for it. What it sent
    /// before stays to be read.
    pub async fn is_closed(&mut self) -> bool {
        const KEEP_MAX: usize = 256 * 1024;
        std::future::poll_fn(|cx| {
            let mut buf = [0u8; 4096];
            while self.prefix.len() < KEEP_MAX {
                let mut read = ReadBuf::new(&mut buf);
                match Pin::new(&mut self.inner).poll_read(cx, &mut read) {
                    Poll::Pending => return Poll::Ready(false),
                    Poll::Ready(Ok(())) if !read.filled().is_empty() => self.prefix.extend_from_slice(read.filled()),
                    Poll::Ready(_) => return Poll::Ready(true),
                }
            }
            Poll::Ready(false)
        })
        .await
    }
}

impl<S: AsyncRead + Unpin> AsyncRead for Prefixed<S> {
    fn poll_read(mut self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &mut ReadBuf<'_>) -> Poll<io::Result<()>> {
        if self.pos < self.prefix.len() {
            let n = (self.prefix.len() - self.pos).min(buf.remaining());
            let start = self.pos;
            buf.put_slice(&self.prefix[start..start + n]);
            self.pos += n;
            if self.pos == self.prefix.len() {
                self.prefix = Vec::new();
                self.pos = 0;
            }
            return Poll::Ready(Ok(()));
        }
        Pin::new(&mut self.inner).poll_read(cx, buf)
    }
}

impl<S: AsyncWrite + Unpin> AsyncWrite for Prefixed<S> {
    fn poll_write(mut self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &[u8]) -> Poll<io::Result<usize>> {
        Pin::new(&mut self.inner).poll_write(cx, buf)
    }
    fn poll_flush(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
        Pin::new(&mut self.inner).poll_flush(cx)
    }
    fn poll_shutdown(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
        Pin::new(&mut self.inner).poll_shutdown(cx)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio::io::{AsyncReadExt, AsyncWriteExt};

    #[tokio::test]
    async fn tells_that_the_stream_was_closed_and_loses_nothing() {
        let (mut app, stream) = tokio::io::duplex(1 << 16);
        let mut stream = Prefixed::new(b"one ".to_vec(), stream);
        assert!(!stream.is_closed().await);
        app.write_all(b"two ").await.unwrap();
        assert!(!stream.is_closed().await);
        // With a part of it read already.
        stream.read_exact(&mut [0u8; 2]).await.unwrap();
        app.write_all(b"three").await.unwrap();
        drop(app);
        assert!(stream.is_closed().await);
        let mut rest = String::new();
        stream.read_to_string(&mut rest).await.unwrap();
        assert_eq!(rest, "e two three");
        // With all of it read.
        assert!(stream.is_closed().await);
    }
}

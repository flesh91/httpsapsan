//! Body wrapper that streams data through and keeps a copy in the flow store.

use std::pin::Pin;
use std::sync::Arc;
use std::task::{Context, Poll};

use bytes::Bytes;
use http_body::{Body, Frame, SizeHint};
use http_body_util::{combinators::BoxBody, BodyExt, Empty, Full};

use crate::store::{FlowStore, Part};

pub type BoxError = Box<dyn std::error::Error + Send + Sync>;
pub type ProxyBody = BoxBody<Bytes, BoxError>;

pub struct TeeBody<B> {
    inner: B,
    store: Arc<FlowStore>,
    id: i64,
    part: Part,
    done: bool,
}

impl<B> TeeBody<B> {
    pub fn new(inner: B, store: Arc<FlowStore>, id: i64, part: Part) -> Self {
        Self { inner, store, id, part, done: false }
    }

    fn complete(&mut self, error: Option<String>) {
        if self.done {
            return;
        }
        self.done = true;
        if self.part == Part::Request {
            if error.is_some() {
                self.store.cut(self.id);
            }
            self.store.sent(self.id);
        } else {
            match error {
                Some(e) => self.store.fail(self.id, e),
                None => self.store.finish(self.id),
            }
        }
    }
}

impl<B> Body for TeeBody<B>
where
    B: Body<Data = Bytes> + Unpin,
    B::Error: std::fmt::Display,
{
    type Data = Bytes;
    type Error = B::Error;

    fn poll_frame(
        mut self: Pin<&mut Self>,
        cx: &mut Context<'_>,
    ) -> Poll<Option<Result<Frame<Bytes>, Self::Error>>> {
        match Pin::new(&mut self.inner).poll_frame(cx) {
            Poll::Ready(Some(Ok(frame))) => {
                if let Some(data) = frame.data_ref() {
                    self.store.append_body(self.id, self.part, data);
                }
                Poll::Ready(Some(Ok(frame)))
            }
            Poll::Ready(Some(Err(e))) => {
                let msg = format!("body: {e}");
                self.complete(Some(msg));
                Poll::Ready(Some(Err(e)))
            }
            Poll::Ready(None) => {
                self.complete(None);
                Poll::Ready(None)
            }
            Poll::Pending => Poll::Pending,
        }
    }

    fn is_end_stream(&self) -> bool {
        self.inner.is_end_stream()
    }

    fn size_hint(&self) -> SizeHint {
        self.inner.size_hint()
    }
}

impl<B> Drop for TeeBody<B> {
    fn drop(&mut self) {
        // Empty bodies may never be polled; a dropped half-read body means the peer went away.
        if !self.done {
            self.done = true;
            if self.part == Part::Request {
                self.store.sent(self.id);
            } else {
                self.store.finish(self.id);
            }
        }
    }
}

pub fn full(data: impl Into<Bytes>) -> ProxyBody {
    Full::new(data.into()).map_err(|never| match never {}).boxed()
}

pub fn empty() -> ProxyBody {
    Empty::<Bytes>::new().map_err(|never| match never {}).boxed()
}

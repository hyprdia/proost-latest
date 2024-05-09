//! Traces to record the path taken by an algorithm over a structure.
//!
//! Traces are used by the typecheck to provide additional information about any error that it may
//! encounter in a normal execution.

use core::slice;

use crate::error::Error;

/// An element of a trace that indicates which branch has been taken at each step of the execution
/// of an algorithm.
///
/// Please note that there are only two possible values since the structures of interest have at
/// most two children.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Trace {
    /// Left branch.
    Left,

    /// Right branch.
    Right,
}

/// Types that generates a trace when executed.
///
/// See also: [`TraceableError`].
pub trait Traceable<T> {
    /// Returns the specific element, given by the `trace`.
    fn apply_trace(&self, trace: &mut Iter) -> T;
}

/// Utility trait simplifying the use of [`Trace`] in error handling contexts.
pub trait TraceableError {
    /// Appends a trace from which the error comes.
    #[must_use]
    fn trace_err(self, trace: Trace) -> Self;
}

impl<T> TraceableError for Result<T, Error<'_>> {
    #[inline]
    fn trace_err(self, trace: Trace) -> Self {
        self.map_err(|mut err| {
            err.trace.push(trace);
            err
        })
    }
}

/// An iterator on the trace that was yielded by the kernel through an error.
#[allow(clippy::single_char_lifetime_names)]
pub struct Iter<'a>(slice::Iter<'a, Trace>);

impl Iterator for Iter<'_> {
    type Item = Trace;

    #[inline]
    fn next(&mut self) -> Option<Self::Item> {
        self.0.next_back().copied()
    }
}

#[allow(clippy::single_char_lifetime_names)]
impl<'a> IntoIterator for &'a Error<'_> {
    type IntoIter = Iter<'a>;
    type Item = Trace;

    #[inline]
    fn into_iter(self) -> Self::IntoIter {
        Iter(self.trace.iter())
    }
}

enum FailureKind { other, network, http, session }

sealed class Result<T> { const Result(); }
class Ok<T> extends Result<T> {
  final T value;
  const Ok(this.value);
}
class Err<T> extends Result<T> {
  final String msg;
  final FailureKind kind;
  const Err(this.msg, {this.kind = FailureKind.other});
}

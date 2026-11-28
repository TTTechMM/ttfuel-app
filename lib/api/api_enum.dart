/// Reading an enum the API sends by name, such as `"octane92"` or `"sell"`.
extension ApiEnum<T extends Enum> on List<T> {
  /// The value named [name]. Anything else is a [TypeError], which
  /// `ApiClient` reports as a response the app can't read.
  T fromApi(Object? name) => firstWhere(
    (value) => value.name == name,
    orElse: () => throw TypeError(),
  );
}

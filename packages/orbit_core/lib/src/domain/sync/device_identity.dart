/// This installation's stable ID. Made once on first launch and never
/// changed; stamped on every change so sync knows which device made it.
final class DeviceIdentity {
  const DeviceIdentity(this.id);

  final String id;

  @override
  String toString() => 'DeviceIdentity($id)';
}

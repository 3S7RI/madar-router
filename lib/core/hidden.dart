/// Hosts and paths are kept as scrambled bytes and put back together at
/// runtime. Nothing in the built library spells an endpoint out in plain text,
/// so `strings` on the APK does not hand anyone the addresses the app talks to.
///
/// This raises the bar for reading; it is not secrecy. Whatever the app can
/// rebuild, someone running the app can rebuild too.
const _pad = <int>[0x5a, 0x37, 0xc1, 0x24, 0x8e, 0x63, 0xf0, 0x19];

String hidden(List<int> bytes) => String.fromCharCodes(
      [for (var i = 0; i < bytes.length; i++) bytes[i] ^ _pad[i % _pad.length]],
    );

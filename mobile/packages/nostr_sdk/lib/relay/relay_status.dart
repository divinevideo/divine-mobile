import 'client_connected.dart';
import 'relay_type.dart';

class RelayStatus {
  int relayType;

  String addr;

  bool writeAccess;

  bool readAccess;

  /// Whether the relay has asked the current socket for NIP-42 AUTH: it sent
  /// a challenge, or refused with `auth-required` a publish the pool was
  /// awaiting. A refused fire-and-forget write does not set it.
  ///
  /// Cleared with [authed] whenever the socket is replaced, and when
  /// [Relay.connect] is called on a live socket, which the relay may not
  /// challenge again. A relay may challenge only as it refuses a read that
  /// needs sign-in, so a socket it has not challenged is treated like one to
  /// a relay that does not gate: writes go out instead of waiting for an AUTH
  /// that may never come. A later challenge sets this again.
  bool alwaysAuth;

  RelayStatus(
    this.addr, {
    this.relayType = RelayType.normal,
    this.writeAccess = true,
    this.readAccess = true,
    this.alwaysAuth = false,
  });

  int connected = ClientConnected.disconnect;

  // bool noteAble = true;
  // bool dmAble = true;
  // bool profileAble = true;
  // bool globalAble = true;

  int _noteReceived = 0;

  int get noteReceived => _noteReceived;

  bool authed = false;

  void noteReceive({DateTime? dt}) {
    _noteReceived++;
    dt ??= DateTime.now();
    lastNoteTime = dt;
  }

  int _queryNum = 0;

  int get queryNum => _queryNum;

  void onQuery({DateTime? dt}) {
    _queryNum++;
    dt ??= DateTime.now();
    lastQueryTime = dt;
  }

  int _error = 0;

  int get error => _error;

  void onError({DateTime? dt}) {
    _error++;
    dt ??= DateTime.now();
    lastErrorTime = dt;
  }

  DateTime connectTime = DateTime.now();

  DateTime? lastQueryTime;

  DateTime? lastNoteTime;

  DateTime? lastErrorTime;
}

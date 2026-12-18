import 'package:uuid/uuid.dart';

const String kPengaturanWoUuid = 'wo-settings-npt-default';

const Uuid _uuid = Uuid();

String newUuidV4() => _uuid.v4();

String junctionUuid(String parentUuid, String childUuid) =>
    '$parentUuid::$childUuid';

String nowIsoUtc() => DateTime.now().toUtc().toIso8601String();

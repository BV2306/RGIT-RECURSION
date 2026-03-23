import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';

class JitsiService {
  final JitsiMeet _jitsiMeet = JitsiMeet();

  /// Join a Jitsi meeting room
  Future<void> joinMeeting({
    required String roomName,
    required String displayName,
    required String email,
    bool audioMuted = false,
    bool videoMuted = false,
  }) async {
    final options = JitsiMeetConferenceOptions(
      serverURL: 'https://meet.jit.si',
      room: roomName,
      userInfo: JitsiMeetUserInfo(
        displayName: displayName,
        email: email,
      ),
      configOverrides: {
        'startWithAudioMuted': audioMuted,
        'startWithVideoMuted': videoMuted,
        'prejoinPageEnabled': false,
      },
      featureFlags: {
        FeatureFlags.addPeopleEnabled: false,
        FeatureFlags.welcomePageEnabled: false,
        FeatureFlags.preJoinPageEnabled: false,
        FeatureFlags.unsafeRoomWarningEnabled: false,
        FeatureFlags.pipEnabled: true,
        FeatureFlags.chatEnabled: true,
      },
    );

    await _jitsiMeet.join(options);
  }
}

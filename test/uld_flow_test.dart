import 'package:flutter_test/flutter_test.dart';
import 'package:difa_plus/controllers/uld_controller.dart';
import 'package:difa_plus/core/utils/auth_flow.dart';
import 'package:difa_plus/models/user_account.dart';

void main() {
  group('ULD Flow & Logic Tests', () {
    test('UserAccount parsing for ULD role', () {
      final map = {
        'email': 'uld@kampus.ac.id',
        'fullName': 'Tim ULD',
        'role': 'uld',
        'createdAt': '2026-11-27T10:00:00.000Z',
      };
      final user = UserAccount.fromMap('uld_123', map);

      expect(user.uid, equals('uld_123'));
      expect(user.role, equals(UserRole.uld));
      expect(user.role.label, equals('ULD'));
    });

    test('routeAfterLogin returns /uld when user is ULD', () {
      final uldUser = UserAccount(
        uid: 'uld_1',
        email: 'uld@test.com',
        fullName: 'Admin ULD',
        role: UserRole.uld,
        createdAt: DateTime.now(),
      );

      final route = routeAfterLogin(
        account: uldUser,
        viaGoogle: false,
        isNewAccount: false,
        needsProfileSetup: false,
      );

      expect(route, equals('/uld'));
    });

    test('UldController initial state', () {
      final controller = UldController();

      expect(controller.overviewStatus, equals(UldLoadStatus.idle));
      expect(controller.reportsStatus, equals(UldLoadStatus.idle));
      expect(controller.companionsStatus, equals(UldLoadStatus.idle));
      expect(controller.studentsStatus, equals(UldLoadStatus.idle));
      expect(controller.reports, isEmpty);
      expect(controller.companions, isEmpty);
      expect(controller.students, isEmpty);
    });
  });
}

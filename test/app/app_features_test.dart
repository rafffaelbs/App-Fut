import 'package:app_do_fut/app/app_features.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFeatures.personal()', () {
    test('possui todos os valores esperados para o flavor personal', () {
      const features = AppFeatures.personal();

      expect(features.hasAuth, isTrue);
      expect(features.hasMembershipManagement, isTrue);
      expect(features.hasCosmetics, isTrue);
      expect(features.hasGoalSounds, isTrue);
      expect(features.hasAuditLog, isTrue);
      expect(features.hasSiteSync, isTrue);
      expect(features.hasCloudDraftSync, isTrue);
      expect(features.hasAdminDebug, isTrue);
      expect(features.hasDbExportImport, isFalse);
      expect(features.isReadOnly, isFalse);
      expect(features.useLocalizedCardLabels, isFalse);
    });
  });

  group('AppFeatures.webReadonly()', () {
    test('possui todos os valores esperados para o flavor web_readonly', () {
      const features = AppFeatures.webReadonly();

      expect(features.hasAuth, isFalse);
      expect(features.hasMembershipManagement, isFalse);
      expect(features.hasCosmetics, isTrue);
      expect(features.hasGoalSounds, isFalse);
      expect(features.hasAuditLog, isFalse);
      expect(features.hasSiteSync, isFalse);
      expect(features.hasCloudDraftSync, isFalse);
      expect(features.hasAdminDebug, isFalse);
      expect(features.hasDbExportImport, isFalse);
      expect(features.isReadOnly, isTrue);
      expect(features.useLocalizedCardLabels, isFalse);
    });

    test('canAdminister sempre retorna false mesmo com isAdmin=true', () {
      const features = AppFeatures.webReadonly();
      expect(features.canAdminister(true), isFalse);
      expect(features.canAdminister(false), isFalse);
    });
  });

  group('AppFeatures.public()', () {
    test('possui todos os valores esperados para o flavor public (Pelada Raiz)', () {
      const features = AppFeatures.public();

      expect(features.hasAuth, isFalse);
      expect(features.hasMembershipManagement, isFalse);
      expect(features.hasCosmetics, isFalse);
      expect(features.hasGoalSounds, isFalse);
      expect(features.hasAuditLog, isFalse);
      expect(features.hasSiteSync, isFalse);
      expect(features.hasCloudDraftSync, isFalse);
      expect(features.hasAdminDebug, isFalse);
      expect(features.hasDbExportImport, isTrue);
      expect(features.isReadOnly, isFalse);
      expect(features.useLocalizedCardLabels, isTrue);
    });

    test('canAdminister respeita isAdmin pois isReadOnly=false', () {
      const features = AppFeatures.public();
      expect(features.canAdminister(true), isTrue);
      expect(features.canAdminister(false), isFalse);
    });
  });

  group('AppFeatures.canAdminister', () {
    test('isAdmin=true e isReadOnly=false retorna true', () {
      const features = AppFeatures(
        hasAuth: true,
        hasMembershipManagement: true,
        hasCosmetics: true,
        hasGoalSounds: true,
        hasAuditLog: true,
        hasSiteSync: true,
        hasCloudDraftSync: true,
        hasAdminDebug: true,
        hasDbExportImport: false,
        isReadOnly: false,
        useLocalizedCardLabels: false,
      );

      expect(features.canAdminister(true), isTrue);
    });

    test('isAdmin=false e isReadOnly=false retorna false', () {
      const features = AppFeatures(
        hasAuth: true,
        hasMembershipManagement: true,
        hasCosmetics: true,
        hasGoalSounds: true,
        hasAuditLog: true,
        hasSiteSync: true,
        hasCloudDraftSync: true,
        hasAdminDebug: true,
        hasDbExportImport: false,
        isReadOnly: false,
        useLocalizedCardLabels: false,
      );

      expect(features.canAdminister(false), isFalse);
    });

    test('isAdmin=true e isReadOnly=true retorna false', () {
      const features = AppFeatures(
        hasAuth: false,
        hasMembershipManagement: false,
        hasCosmetics: true,
        hasGoalSounds: false,
        hasAuditLog: false,
        hasSiteSync: false,
        hasCloudDraftSync: false,
        hasAdminDebug: false,
        hasDbExportImport: false,
        isReadOnly: true,
        useLocalizedCardLabels: false,
      );

      expect(features.canAdminister(true), isFalse);
    });

    test('isAdmin=false e isReadOnly=true retorna false', () {
      const features = AppFeatures(
        hasAuth: false,
        hasMembershipManagement: false,
        hasCosmetics: true,
        hasGoalSounds: false,
        hasAuditLog: false,
        hasSiteSync: false,
        hasCloudDraftSync: false,
        hasAdminDebug: false,
        hasDbExportImport: false,
        isReadOnly: true,
        useLocalizedCardLabels: false,
      );

      expect(features.canAdminister(false), isFalse);
    });
  });
}

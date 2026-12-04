import 'dart:io';

import 'package:path/path.dart' as p;

import '../platform/platform_services.dart';
import 'update_controller.dart';
import 'update_models.dart';
import 'update_service.dart';
import 'update_store.dart';
import 'update_transport.dart';

class UpdateRuntime {
  const UpdateRuntime._();

  static UpdateController create({required String databasePath}) {
    final provider = PlatformPackageVersionProvider();
    final stateFile = File(
      p.join(p.dirname(databasePath), 'update-check.json'),
    );
    UpdateChannel channel;
    UpdateService service;
    try {
      const rawChannel = String.fromEnvironment(
        'CAPC_UPDATE_CHANNEL',
        defaultValue: 'stable',
      );
      channel = UpdateChannel.parse(rawChannel);
      service = switch (appPlatform.kind) {
        CapcPlatformKind.windows when !_automaticWindowsUpdates =>
          UnavailableUpdateService(
            versionProvider: provider,
            currentPlatform: UpdatePlatform.windows,
            reason: manualUpdateMessage,
          ),
        CapcPlatformKind.android when _manualDistribution =>
          UnavailableUpdateService(
            versionProvider: provider,
            currentPlatform: UpdatePlatform.android,
            reason: manualUpdateMessage,
          ),
        CapcPlatformKind.windows => _windows(provider),
        CapcPlatformKind.android => AndroidUpdateService(
          versionProvider: provider,
          gateway: PlayCoreUpdateGateway(),
        ),
        CapcPlatformKind.ios => UnavailableUpdateService(
          versionProvider: provider,
          currentPlatform: UpdatePlatform.ios,
          reason:
              'En iPhone o iPad, instala la nueva IPA con Sideloadly. Tus datos locales se conservan.',
        ),
      };
    } on UpdateException catch (error) {
      channel = UpdateChannel.stable;
      service = UnavailableUpdateService(
        versionProvider: provider,
        currentPlatform: switch (appPlatform.kind) {
          CapcPlatformKind.windows => UpdatePlatform.windows,
          CapcPlatformKind.android => UpdatePlatform.android,
          CapcPlatformKind.ios => UpdatePlatform.ios,
        },
        reason: error.message,
      );
    }
    return UpdateController(
      service: service,
      store: FileUpdateCheckStore(stateFile),
      channel: channel,
    );
  }

  /// Builds distributed outside Google Play and the signed update server
  /// (for example by a download link) pass
  /// `--dart-define=CAPC_UPDATE_DISTRIBUTION=manual`.
  static const _distribution = String.fromEnvironment(
    'CAPC_UPDATE_DISTRIBUTION',
  );
  static bool get _manualDistribution =>
      _distribution.trim().toLowerCase() == 'manual';

  /// The Windows updater can only install installers signed by a known
  /// publisher; without one every install would be rejected.
  static bool get _automaticWindowsUpdates =>
      !_manualDistribution &&
      WindowsUpdateConfiguration.fromEnvironment().expectedPublisher.isNotEmpty;

  static const manualUpdateMessage =
      'Para actualizar, descarga la nueva versión desde el enlace oficial de CAPC MULTISERVICIO e instálala encima de la actual. Tus datos locales se conservan.';

  static WindowsUpdateService _windows(PackageVersionProvider provider) {
    final configuration = WindowsUpdateConfiguration.fromEnvironment();
    final policy = UpdateSecurityPolicy(
      allowedHosts: configuration.allowedHosts,
    );
    return WindowsUpdateService(
      versionProvider: provider,
      configuration: configuration,
      transport: HttpUpdateTransport(policy: policy),
      signatureVerifier: PowerShellAuthenticodeVerifier(),
      launcher: InnoInstallerLauncher(),
      temporaryDirectory: appPlatform.temporaryDirectory,
    );
  }
}

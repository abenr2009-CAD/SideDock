// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SideDockCore",
    platforms: [.macOS(.v13)],
    products: [.library(name: "SideDockCore", targets: ["SideDockCore"])],
    targets: [
        .target(name: "SideDockCore", path: "SideDock", exclude: [
            "App", "Assets.xcassets", "Brand", "Components", "DesignSystem", "ViewModels", "Views", "Info.plist",
            "Services/AppSharingService.swift", "Services/DailyRefreshShortcut.swift", "Services/ExpirationNotificationScheduler.swift",
            "Services/GitHubCredentialStore.swift", "Services/GitHubUpdateDownloadStore.swift", "Services/GitHubUpdateNotificationScheduler.swift",
            "Services/GitHubUpdateScanner.swift", "Services/GitHubUpdateService.swift", "Services/IPAImportStore.swift", "Services/LocalVPNService.swift",
            "Services/PairingSetupImporter.swift", "Services/ProgressFileDownload.swift", "Services/SideDockCertificateExport.swift",
            "Services/SideDockDataDirectory.swift", "Services/SideDockLogStorage.swift", "Services/SideDockStorageUsage.swift",
            "Services/SideStoreOperationService.swift", "Services/SigningAccountStore.swift", "Services/SigningExpiry.swift",
            "Services/AppOffloadService.swift", "Services/SideDockDiagnostics.swift",
            "Services/IPAImportDownloadStore.swift", "Services/RefreshFailureReport.swift", "Services/UpdateSuccessRecord.swift",
            "Services/LiveContainerSharedAccess.swift",
            "Services/UpdateSigningIdentityStore.swift", "Services/NativeInstallReplacementReview.swift", "Services/StandaloneCertificateSigning.swift", "Services/GitHubAccountSession.swift", "Services/ManagedStorageFiles.swift"
        ], sources: [
            "Models/GitHubBuildTracking.swift",
            "Models/ImportedIPA.swift",
            "Models/UpdateSigningIdentity.swift",
            "Models/ImportedCertificateCatalog.swift",
            "Models/SideDockTransferIdentifiers.swift",
            "Models/LiveContainerModels.swift",
            "Models/GitHubUpdateConfiguration.swift",
            "Services/GitHubHistoryClient.swift",
            "Services/GitHubHistoryStore.swift",
            "Services/GitHubDiagnosticsStore.swift",
            "Services/DiagnosticsStore.swift",
            "Services/UnsavedSettingsCoordinator.swift",
            "Services/GitHubUpdateDiscovery.swift",
            "Services/AnisetteConfiguration.swift",
            "Services/DailyRefreshReminderPlan.swift",
            "Services/SigningIdentityPolicy.swift",
            "Services/InstallReplacementPolicy.swift",
            "Services/AppInstallationState.swift",
            "Services/CertificateExportPolicy.swift",
            "Services/StorageArchiveImportance.swift",
            "Services/AppIconVariant.swift",
            "Services/RemoteAnisetteConfiguration.swift",
            "Services/AnisetteErrorHint.swift",
            "Services/LiveContainerScanner.swift",
            "Services/LiveContainerStore.swift",
            "Services/LiveContainerSharedStorage.swift",
            "Services/GitHubUpdateConfigurationStore.swift",
            "Services/SideDockStorageCleanup.swift",
            "Services/MachODylibInserter.swift",
            "Services/NowPlayingHandoff.swift"
        ]),
        .testTarget(name: "SideDockCoreTests", dependencies: ["SideDockCore"], path: "Tests/SideDockCoreTests")
    ],
    swiftLanguageModes: [.v5]
)

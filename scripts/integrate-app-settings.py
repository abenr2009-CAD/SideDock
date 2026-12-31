"""Apply SideDock's per-app signing settings and foreign-link forwarding to pinned vendor sources."""
from pathlib import Path
import sys

root = Path(sys.argv[1])


def edit(relative, old, new):
    path = root / relative
    source = path.read_text(encoding="utf-8")
    if source.count(old) != 1:
        raise SystemExit(f"Expected one integration anchor in {relative}: {old!r}")
    path.write_text(source.replace(old, new), encoding="utf-8")


# Incoming links: log what iOS delivered, then forward links for other apps' schemes.
edit("SideStore/DeepLinks/URLHandler.swift",
     '        debugLog("[URLHandler] handle(_:) called with URL: \\(url.absoluteString)")\n',
     '        debugLog("[URLHandler] handle(_:) called with URL: \\(url.absoluteString)")\n'
     '        SideDockLinkLog.record("Received \\(SideDockLinkLog.describe(url))")\n')
edit("SideStore/DeepLinks/URLHandler.swift",
     "        if SideDockIncomingIPA.handle(url) { return true }\n",
     "        if SideDockIncomingIPA.handle(url) { return true }\n"
     "        if SideDockForeignLink.handle(url) { return true }\n")

# Taps can also arrive as user activities rather than links. Log them so device tests show it.
edit("AltStore/SceneDelegate.swift",
     "        if let context = connectionOptions.urlContexts.first\n",
     '        SideDockLinkLog.recordActivities(connectionOptions.userActivities, source: "Launch")\n'
     "        if let context = connectionOptions.urlContexts.first\n")
edit("AltStore/SceneDelegate.swift",
     "    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>)\n",
     "    func scene(_ scene: UIScene, continue userActivity: NSUserActivity)\n"
     "    {\n"
     '        SideDockLinkLog.recordActivity(userActivity, source: "Continue")\n'
     "    }\n"
     "\n"
     "    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>)\n")

# Per-app Info.plist settings, recorded as applied only once the signed app installs.
edit("SideStore/Core/Operations/OperationContexts.swift",
     "    var customInfoPlistRemovedKeysByBundleID: [String: Set<String>] = [:]\n",
     "    var customInfoPlistRemovedKeysByBundleID: [String: Set<String>] = [:]\n"
     "    var sideDockSignedSettings: [String: Bool] = [:]\n"
     "    var sideDockSignedNowPlaying: [String: Bool] = [:]\n"
     "    var sideDockSignedRedirectNowPlaying: [String: Bool] = [:]\n")
edit("SideStore/Core/Operations/PipelineOperations/ResignAppOperation.swift",
     "        try InfoPlistParser(dictionary: infoDictionary).write(to: appBundle.infoPlistURL)\n",
     "        self.context.sideDockSignedSettings[self.context.bundleIdentifier] = SideDockAppSettings.applySigningOverrides(\n"
     "            to: &infoDictionary, appBundleIdentifier: self.context.bundleIdentifier)\n"
     "        try InfoPlistParser(dictionary: infoDictionary).write(to: appBundle.infoPlistURL)\n")
# Attach or strip the Hide-from-Now-Playing library on the staged bundle, before signing.
edit("SideStore/Core/Operations/PipelineOperations/ResignAppOperation.swift",
     "        return appBundleURL\n",
     "        self.context.sideDockSignedNowPlaying[self.context.bundleIdentifier] = SideDockTweakInjector.applyNowPlayingSetting(\n"
     "            appBundleURL: appBundleURL, appBundleIdentifier: self.context.bundleIdentifier)\n"
     "        let sideDockSigningGroup = ((self.context.useMainProfile ? profiles.values.first : profiles[self.context.targetBundleIdentifier]) ?? profiles.values.first)?\n"
     "            .entitlements[.applicationIdentifier] as? String\n"
     "        self.context.sideDockSignedRedirectNowPlaying[self.context.bundleIdentifier] = SideDockTweakInjector.applyNowPlayingReporter(\n"
     "            appBundleURL: appBundleURL, appBundleIdentifier: self.context.bundleIdentifier, keychainGroup: sideDockSigningGroup)\n"
     "        return appBundleURL\n")
edit("SideStore/Core/Operations/PipelineOperations/CacheResignedMetadataOperation.swift",
     "        try await super.executePreconditionCheck(parentProgress: parentProgress)\n",
     "        try await super.executePreconditionCheck(parentProgress: parentProgress)\n"
     "        SideDockAppSettings.recordSigned(self.context.sideDockSignedSettings)\n"
     "        SideDockAppSettings.recordSignedNowPlaying(self.context.sideDockSignedNowPlaying)\n"
     "        SideDockAppSettings.recordSignedRedirectNowPlaying(self.context.sideDockSignedRedirectNowPlaying)\n")

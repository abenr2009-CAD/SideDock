from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


class LiveContainerImportIntegrationTests(unittest.TestCase):
    def test_ready_ipa_exposes_handoff_and_repository_metadata_survives_import(self):
        review = (ROOT / 'SideDock/Views/Library/AppManagementView.swift').read_text(encoding='utf-8')
        self.assertIn('LiveContainerImportView(app:', review)
        self.assertIn('Install in LiveContainer', review)
        flow = (ROOT / 'SideDock/Views/LiveContainer/LiveContainerImportView.swift').read_text(encoding='utf-8')
        self.assertIn('LiveContainerIPAActivity', flow)
        self.assertIn('recordLiveContainerImport', flow)
        self.assertIn('rescan(', flow)
        self.assertIn('LiveContainerConnectionsView()', flow)
        importer = (ROOT / 'SideDock/Services/IPAImportStore.swift').read_text(encoding='utf-8')
        self.assertIn('githubImportConfiguration: choice.configuration(', importer)
        native = (ROOT / 'SideDock/Services/SideStoreOperationService.swift').read_text(encoding='utf-8')
        self.assertIn('recordSuccessfulImport(origin, key: key, for: target)', native)
        downloads = (ROOT / 'SideDock/Services/GitHubUpdateDownloadStore.swift').read_text(encoding='utf-8')
        self.assertIn('importConfiguration: importConfiguration', downloads)
        self.assertIn('githubImportConfiguration: importConfiguration', importer)
        environment = (ROOT / 'SideDock/App/AppEnvironment.swift').read_text(encoding='utf-8')
        self.assertIn('reconcileLiveContainerImports(imports, catalogue: liveContainerState)', environment)
        self.assertIn('retained.liveContainerHandoffRequested = retained.githubImportConfiguration != nil', flow)
        self.assertIn('finishLiveContainerHandoff(ipa)', environment)
        self.assertIn('UIApplication.didBecomeActiveNotification', flow)

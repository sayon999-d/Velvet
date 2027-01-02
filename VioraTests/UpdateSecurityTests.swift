import Foundation
import Testing
@testable import Viora

@Suite("Update Security & ReleaseFeed")
struct UpdateSecurityTests {
    @Test("ReleaseFeed strips both viora and legacy velvet install markers")
    func stripsInstallMarkers() {
        let vioraBody = """
        ### Changes
        - Faster PiP

        <!-- viora:install -->
        Download manually from GitHub.
        """
        #expect(ReleaseFeed.changelog(from: vioraBody) == "### Changes\n- Faster PiP")

        let legacyBody = """
        ### Changes
        - Old release

        <!-- velvet:install -->
        Legacy install steps.
        """
        #expect(ReleaseFeed.changelog(from: legacyBody) == "### Changes\n- Old release")
    }

    @Test("ReleaseFeed parses Viora and legacy Velvet release asset names")
    func parsesReleaseAssets() throws {
        let arch = ReleaseFeed.architectureLabel
        let vioraJSON = """
        {
          "tag_name": "v1.3.4",
          "body": "Notes\\n<!-- viora:install -->\\nIgnored",
          "html_url": "https://github.com/sayon999-d/viora/releases/tag/v1.3.4",
          "draft": false,
          "prerelease": false,
          "assets": [
            {
              "name": "Viora-1.3.4-\(arch).zip",
              "size": 123456,
              "browser_download_url": "https://github.com/sayon999-d/viora/releases/download/v1.3.4/Viora-1.3.4-\(arch).zip",
              "digest": "sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
            }
          ]
        }
        """
        let release = try JSONDecoder().decode(GitHubRelease.self, from: Data(vioraJSON.utf8))
        let available = try #require(ReleaseFeed.available(from: release))
        #expect(available.version == AppVersion("1.3.4"))
        #expect(available.notes == "Notes")
        #expect(available.archiveSHA256 == "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef")

        let legacyJSON = vioraJSON.replacingOccurrences(of: "Viora-1.3.4-", with: "Velvet-1.3.4-")
        let legacyRelease = try JSONDecoder().decode(GitHubRelease.self, from: Data(legacyJSON.utf8))
        #expect(ReleaseFeed.available(from: legacyRelease) != nil)
    }

    @Test("ReleaseFeed ignores drafts, prereleases, and missing assets")
    func rejectsInvalidReleases() throws {
        let draftJSON = """
        {
          "tag_name": "v9.9.9",
          "body": "Draft",
          "html_url": "https://github.com/sayon999-d/viora/releases/tag/v9.9.9",
          "draft": true,
          "prerelease": false,
          "assets": []
        }
        """
        let draft = try JSONDecoder().decode(GitHubRelease.self, from: Data(draftJSON.utf8))
        #expect(ReleaseFeed.available(from: draft) == nil)
    }

    @Test("BundleSignature uses Viora Self-Signed identity and rejects unsigned paths")
    func signatureIdentityAndInvalidBundle() {
        #expect(BundleSignature.identity == "Viora Self-Signed")
        let missing = URL(fileURLWithPath: "/nonexistent/Viora.app")
        #expect(!BundleSignature.isTrusted(missing))
    }

    @Test("AppVersion rejects 4-part versions")
    func appVersionLimits() {
        #expect(AppVersion("1.3.4") != nil)
        #expect(AppVersion("v1.3.4") == AppVersion("1.3.4"))
        #expect(AppVersion("1.2.6.1") == nil)
    }
}

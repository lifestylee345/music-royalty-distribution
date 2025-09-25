import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Test artist registration",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get("deployer")!;
        const artist = accounts.get("wallet_1")!;
        
        let block = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Taylor Swift"),
                    types.ascii("Grammy-winning singer-songwriter known for pop and country music"),
                    types.ascii("Pop"),
                    types.ascii("USA"),
                    types.ascii("@taylorswift13")
                ],
                artist.address
            )
        ]);
        
        assertEquals(block.receipts.length, 1);
        assertEquals(block.receipts[0].result, "(ok true)");
        
        // Check artist data
        let artistData = chain.callReadOnlyFn(
            "music-royalty",
            "get-artist",
            [types.principal(artist.address)],
            deployer.address
        );
        
        let result = artistData.result.expectSome().expectTuple();
        assertEquals(result['name'], types.ascii("Taylor Swift"));
        assertEquals(result['genre'], types.ascii("Pop"));
        assertEquals(result['verified'], types.bool(false));
    }
});

Clarinet.test({
    name: "Test artist verification by admin",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get("deployer")!;
        const artist = accounts.get("wallet_1")!;
        
        // First register artist
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Ed Sheeran"),
                    types.ascii("British singer-songwriter"),
                    types.ascii("Folk Pop"),
                    types.ascii("UK"),
                    types.ascii("@edsheeran")
                ],
                artist.address
            )
        ]);
        
        // Verify artist (admin only)
        let verifyBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "verify-artist",
                [types.principal(artist.address)],
                deployer.address
            )
        ]);
        
        assertEquals(verifyBlock.receipts.length, 1);
        assertEquals(verifyBlock.receipts[0].result, "(ok true)");
        
        // Check verification status
        let artistData = chain.callReadOnlyFn(
            "music-royalty",
            "get-artist",
            [types.principal(artist.address)],
            deployer.address
        );
        
        let result = artistData.result.expectSome().expectTuple();
        assertEquals(result['verified'], types.bool(true));
    }
});

Clarinet.test({
    name: "Test album creation",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const artist = accounts.get("wallet_1")!;
        
        // Register artist first
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("The Beatles"),
                    types.ascii("Legendary British rock band"),
                    types.ascii("Rock"),
                    types.ascii("UK"),
                    types.ascii("@thebeatles")
                ],
                artist.address
            )
        ]);
        
        // Create album
        let albumBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "create-album",
                [
                    types.ascii("Abbey Road"),
                    types.uint(196909), // Release date
                    types.ascii("ipfs://album-metadata-hash"),
                    types.ascii("Rock"),
                    types.some(types.ascii("Apple Records"))
                ],
                artist.address
            )
        ]);
        
        assertEquals(albumBlock.receipts.length, 1);
        albumBlock.receipts[0].result.expectOk().expectUint(1);
        
        // Check album data
        let albumData = chain.callReadOnlyFn(
            "music-royalty",
            "get-album",
            [types.uint(1)],
            artist.address
        );
        
        let album = albumData.result.expectSome().expectTuple();
        assertEquals(album['title'], types.ascii("Abbey Road"));
        assertEquals(album['artist'], types.principal(artist.address));
    }
});

Clarinet.test({
    name: "Test track registration",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const artist = accounts.get("wallet_1")!;
        
        // Register artist
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Adele"),
                    types.ascii("British soul singer"),
                    types.ascii("Soul"),
                    types.ascii("UK"),
                    types.ascii("@adele")
                ],
                artist.address
            )
        ]);
        
        // Register track
        let trackBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-track",
                [
                    types.ascii("Rolling in the Deep"),
                    types.uint(228), // Duration in seconds
                    types.ascii("Soul"),
                    types.uint(202101), // Release date
                    types.ascii("ipfs://track-metadata-hash"),
                    types.ascii("GBUM71505078"), // ISRC
                    types.none() // No album
                ],
                artist.address
            )
        ]);
        
        assertEquals(trackBlock.receipts.length, 1);
        trackBlock.receipts[0].result.expectOk().expectUint(1);
        
        // Check track data
        let trackData = chain.callReadOnlyFn(
            "music-royalty",
            "get-track",
            [types.uint(1)],
            artist.address
        );
        
        let track = trackData.result.expectSome().expectTuple();
        assertEquals(track['title'], types.ascii("Rolling in the Deep"));
        assertEquals(track['duration'], types.uint(228));
        assertEquals(track['status'], types.ascii("active"));
    }
});

Clarinet.test({
    name: "Test collaborator addition",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const artist = accounts.get("wallet_1")!;
        const collaborator = accounts.get("wallet_2")!;
        
        // Register both artist and collaborator
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Drake"),
                    types.ascii("Canadian rapper and singer"),
                    types.ascii("Hip Hop"),
                    types.ascii("Canada"),
                    types.ascii("@drake")
                ],
                artist.address
            ),
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Future"),
                    types.ascii("American rapper"),
                    types.ascii("Hip Hop"),
                    types.ascii("USA"),
                    types.ascii("@future")
                ],
                collaborator.address
            )
        ]);
        
        // Register track
        let trackBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-track",
                [
                    types.ascii("Life Is Good"),
                    types.uint(255),
                    types.ascii("Hip Hop"),
                    types.uint(202001),
                    types.ascii("ipfs://collaboration-track"),
                    types.ascii("USRC17607839"),
                    types.none()
                ],
                artist.address
            )
        ]);
        
        let trackId = trackBlock.receipts[0].result.expectOk().expectUint(1);
        
        // Add collaborator
        let collaboratorBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "add-collaborator",
                [
                    types.uint(trackId),
                    types.principal(collaborator.address),
                    types.uint(3000), // 30% split
                    types.ascii("featured")
                ],
                artist.address
            )
        ]);
        
        assertEquals(collaboratorBlock.receipts.length, 1);
        assertEquals(collaboratorBlock.receipts[0].result, "(ok true)");
        
        // Check collaborator data
        let collabData = chain.callReadOnlyFn(
            "music-royalty",
            "get-track-collaborator",
            [types.uint(trackId), types.principal(collaborator.address)],
            artist.address
        );
        
        let collab = collabData.result.expectSome().expectTuple();
        assertEquals(collab['split-percentage'], types.uint(3000));
        assertEquals(collab['role'], types.ascii("featured"));
    }
});

Clarinet.test({
    name: "Test revenue distribution",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get("deployer")!;
        const artist = accounts.get("wallet_1")!;
        
        // Setup artist and track
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Billie Eilish"),
                    types.ascii("American singer-songwriter"),
                    types.ascii("Alternative"),
                    types.ascii("USA"),
                    types.ascii("@billieeilish")
                ],
                artist.address
            )
        ]);
        
        let trackBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-track",
                [
                    types.ascii("Bad Guy"),
                    types.uint(194),
                    types.ascii("Alternative"),
                    types.uint(201903),
                    types.ascii("ipfs://bad-guy-metadata"),
                    types.ascii("USUM71900764"),
                    types.none()
                ],
                artist.address
            )
        ]);
        
        let trackId = trackBlock.receipts[0].result.expectOk().expectUint(1);
        
        // Distribute revenue (as deployer/admin)
        let revenueBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "distribute-revenue",
                [
                    types.uint(trackId),
                    types.uint(100000), // 1000 STX revenue
                    types.ascii("streaming"),
                    types.uint(1000000), // 1M plays
                    types.ascii("Global"),
                    types.ascii("Spotify")
                ],
                deployer.address
            )
        ]);
        
        assertEquals(revenueBlock.receipts.length, 1);
        revenueBlock.receipts[0].result.expectOk().expectUint(1);
        
        // Check track revenue update
        let trackData = chain.callReadOnlyFn(
            "music-royalty",
            "get-track",
            [types.uint(trackId)],
            deployer.address
        );
        
        let track = trackData.result.expectSome().expectTuple();
        assertEquals(track['total-plays'], types.uint(1000000));
        assertEquals(track['total-revenue'], types.uint(100000));
        
        // Check artist earnings
        let artistData = chain.callReadOnlyFn(
            "music-royalty",
            "get-artist",
            [types.principal(artist.address)],
            deployer.address
        );
        
        let artistResult = artistData.result.expectSome().expectTuple();
        assertEquals(artistResult['pending-royalties'], types.uint(97000)); // After 3% platform fee
    }
});

Clarinet.test({
    name: "Test licensing agreement",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const artist = accounts.get("wallet_1")!;
        const licensee = accounts.get("wallet_2")!;
        
        // Setup artist and track
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("License Artist"),
                    types.ascii("Artist who licenses tracks"),
                    types.ascii("Electronic"),
                    types.ascii("Germany"),
                    types.ascii("@licenseartist")
                ],
                artist.address
            )
        ]);
        
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-track",
                [
                    types.ascii("Sync License Track"),
                    types.uint(240),
                    types.ascii("Electronic"),
                    types.uint(202302),
                    types.ascii("ipfs://sync-track"),
                    types.ascii("SYNC123456789"),
                    types.none()
                ],
                artist.address
            )
        ]);
        
        // Create license
        let licenseBlock = chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "create-license",
                [
                    types.uint(1),
                    types.principal(licensee.address),
                    types.ascii("sync"),
                    types.uint(52560), // 1 year in blocks
                    types.uint(0), // No fee for test
                    types.ascii("North America")
                ],
                artist.address
            )
        ]);
        
        assertEquals(licenseBlock.receipts.length, 1);
        assertEquals(licenseBlock.receipts[0].result, "(ok true)");
        
        // Check license data
        let licenseData = chain.callReadOnlyFn(
            "music-royalty",
            "get-license",
            [types.uint(1), types.principal(licensee.address)],
            artist.address
        );
        
        let license = licenseData.result.expectSome().expectTuple();
        assertEquals(license['license-type'], types.ascii("sync"));
        assertEquals(license['active'], types.bool(true));
    }
});

Clarinet.test({
    name: "Test platform statistics",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get("deployer")!;
        const artist = accounts.get("wallet_1")!;
        
        // Initial stats should be zero
        let initialStats = chain.callReadOnlyFn(
            "music-royalty",
            "get-platform-stats",
            [],
            deployer.address
        );
        
        let initial = initialStats.result.expectTuple();
        assertEquals(initial['total-artists'], types.uint(0));
        assertEquals(initial['total-tracks'], types.uint(0));
        
        // Register artist and track
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Stats Test Artist"),
                    types.ascii("Testing platform statistics"),
                    types.ascii("Test"),
                    types.ascii("Test Country"),
                    types.ascii("@teststats")
                ],
                artist.address
            )
        ]);
        
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-track",
                [
                    types.ascii("Stats Test Track"),
                    types.uint(200),
                    types.ascii("Test"),
                    types.uint(202303),
                    types.ascii("ipfs://stats-test"),
                    types.ascii("STATS12345678"),
                    types.none()
                ],
                artist.address
            )
        ]);
        
        // Check updated stats
        let updatedStats = chain.callReadOnlyFn(
            "music-royalty",
            "get-platform-stats",
            [],
            deployer.address
        );
        
        let updated = updatedStats.result.expectTuple();
        assertEquals(updated['total-artists'], types.uint(1));
        assertEquals(updated['total-tracks'], types.uint(1));
        assertEquals(updated['next-track-id'], types.uint(2));
    }
});

Clarinet.test({
    name: "Test royalty split calculation",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get("deployer")!;
        const artist = accounts.get("wallet_1")!;
        
        // Setup artist and track
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-artist",
                [
                    types.ascii("Split Test Artist"),
                    types.ascii("Testing split calculations"),
                    types.ascii("Pop"),
                    types.ascii("USA"),
                    types.ascii("@splitartist")
                ],
                artist.address
            )
        ]);
        
        chain.mineBlock([
            Tx.contractCall(
                "music-royalty",
                "register-track",
                [
                    types.ascii("Split Test Track"),
                    types.uint(180),
                    types.ascii("Pop"),
                    types.uint(202304),
                    types.ascii("ipfs://split-test"),
                    types.ascii("SPLIT123456789"),
                    types.none()
                ],
                artist.address
            )
        ]);
        
        // Calculate split for 1000 STX revenue
        let splitCalc = chain.callReadOnlyFn(
            "music-royalty",
            "calculate-royalty-split",
            [types.uint(1), types.uint(100000)], // 1000 STX
            deployer.address
        );
        
        let split = splitCalc.result.expectOk().expectTuple();
        assertEquals(split['total-revenue'], types.uint(100000));
        assertEquals(split['platform-fee'], types.uint(3000)); // 3% of 1000 STX
        assertEquals(split['distributable-amount'], types.uint(97000)); // 970 STX after fee
        assertEquals(split['artist-share'], types.uint(97000)); // Full amount (simplified)
    }
});
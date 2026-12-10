// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test, console2} from "forge-std/Test.sol";

/// Local mainnet-fork checks of the LIVE SnapMidas proxy (impl 0x0c43…a157, upgraded at block
/// 26586968). Nothing here touches a live network: every call runs inside the forked EVM.
/// Run: forge test --match-contract SnapMidasFork -vv   (FORK_URL env, default https://eth.drpc.org)

struct Asset {
    address priceFeed;
    uint16 discountBps;
    uint32 maxAge;
    uint256 maxExposure;
    uint256 exposure;
    uint256 maxPrice;
    uint256 minPrice;
}

interface ISnap {
    function sell(address rwa, uint256 amountIn, uint256 minOut) external returns (uint256);
    function sellReceived(address rwa, uint256 amountIn, uint256 minOut) external returns (uint256);
    function quote(address rwa, uint256 amountIn) external view returns (uint256);
    function maxAmountIn(address rwa) external view returns (uint256);
    function assets(address rwa) external view returns (Asset memory);
    function accounted(address rwa) external view returns (uint256);
    function vaultLiquidity() external view returns (uint256);
    function paused() external view returns (bool);
    function pause() external;
    function unpause() external;
    function owner() external view returns (address);
    function pendingOwner() external view returns (address);
    function pausers() external view returns (address[] memory);
    function redeemers() external view returns (address[] memory);
    function isFiller(address) external view returns (bool);
    function initialize(address) external;
    function upgradeToAndCall(address, bytes calldata) external payable;
    function transferOwnership(address) external;
    function acceptOwnership() external;
    function renounceOwnership() external;
    function setPauser(address, bool) external;
    function setRedeemer(address, bool) external;
    function setFiller(address, bool) external;
    function setMaxExposure(address, uint256) external;
    function setMaxPrice(address, uint256) external;
    function setMinPrice(address, uint256) external;
    function setAsset(address, address, uint16, uint32, uint256, uint256) external;
    function setDepegCheckDisabled(bool) external;
    function withdrawERC20(address, address, uint256) external;
    function fundVault(uint256) external;
    function depositHeld() external;
    function redeemAtMidas(address, uint256) external returns (uint256);
    function bookMidasRedemption(address, address, uint256) external;
    function accountReturned(address, address, uint256, uint256) external;
    function writeOff(address, address, uint256) external;
    function midasVault(address) external view returns (address);
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function approve(address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

interface IVault is IERC20 {
    function convertToAssets(uint256) external view returns (uint256);
    function previewRedeem(uint256) external view returns (uint256);
    function totalAssets() external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

interface IFeed {
    function latestRoundData() external view returns (uint80, int256, uint256, uint256, uint80);
    function decimals() external view returns (uint8);
}

interface ISanctions {
    function isSanctioned(address) external view returns (bool);
}

contract SnapMidasForkTest is Test {
    uint256 constant FORK_BLOCK = 26597998;

    ISnap constant SNAP = ISnap(0xdEEF55CD91aDb852fC6F7eb50a2411696Fd292Fe);
    address constant IMPL = 0x0c433265346b5B5F241BFd8F91f45257D5B4A157;
    address constant MTBILL = 0xDD629E5241CbC5919847783e6C96B2De4754e438;
    address constant FEED = 0x056339C044055819E8Db84E71f5f2E1F536b2E5b;
    address constant STABLE_FEED = 0x32e4Ca443f2Fe86f39b5Ca8fAa667A085016b7Fa;
    IVault constant VAULT = IVault(0x8c106EEDAd96553e64287A5A6839c3Cc78afA3D0);
    IERC20 constant USDC = IERC20(0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48);
    address constant SANCTIONS = 0x574Ad490fE8087B580DB227a8Ca7EfB7C19Dc8C4;
    bytes32 constant STORAGE = 0x456244fe874a97345aefb2ad39ebbde23aa4a21c4fa3b1f7d5cf5a3bfa163fcb;
    bytes32 constant IMPL_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    address owner;
    address seller = makeAddr("seller");
    address attacker = makeAddr("attacker");

    function setUp() public {
        vm.createSelectFork(vm.envOr("FORK_URL", string("https://eth.drpc.org")), FORK_BLOCK);
        owner = SNAP.owner();
    }

    // ---------- helpers ----------
    function _price() internal view returns (uint256 p, uint256 updatedAt) {
        (, int256 a,, uint256 u,) = IFeed(FEED).latestRoundData();
        return (uint256(a), u);
    }

    function _snapValue() internal view returns (uint256) {
        return VAULT.previewRedeem(VAULT.balanceOf(address(SNAP)));
    }

    function _fund(address who, uint256 amt) internal {
        deal(MTBILL, who, amt);
        vm.prank(who);
        IERC20(MTBILL).approve(address(SNAP), type(uint256).max);
    }

    function _mockFeed(address feed, int256 answer, uint256 updatedAt) internal {
        vm.mockCall(
            feed,
            abi.encodeWithSelector(IFeed.latestRoundData.selector),
            abi.encode(uint80(1), answer, updatedAt, updatedAt, uint80(1))
        );
    }

    function _sellExpectRevert(bytes memory reason, uint256 amt) internal {
        _fund(seller, amt);
        vm.prank(seller, seller);
        vm.expectRevert(reason);
        SNAP.sell(MTBILL, amt, 0);
    }

    // ---------- 1. state after the 2026-12-08 upgrade ----------
    function test_postUpgradeStateIsSane() public {
        assertEq(address(uint160(uint256(vm.load(address(SNAP), IMPL_SLOT)))), IMPL, "impl");
        Asset memory a = SNAP.assets(MTBILL);
        uint256 bal = IERC20(MTBILL).balanceOf(address(SNAP));
        console2.log("exposure", a.exposure);
        console2.log("accounted", SNAP.accounted(MTBILL));
        console2.log("mTBILL held", bal);
        console2.log("maxPrice/minPrice", a.maxPrice, a.minPrice);
        console2.log("snap vault value (USDC)", _snapValue());
        console2.log("vaultLiquidity", SNAP.vaultLiquidity());
        assertEq(a.priceFeed, FEED);
        assertLe(a.minPrice, a.maxPrice, "min<=max");
        assertLe(SNAP.accounted(MTBILL), bal, "accounted<=balance");
        assertLe(a.exposure, a.maxExposure, "exposure<=cap");
        // legacy single pauser slot (offset 1, low 20 bytes) is no longer consulted
        address legacy = address(uint160(uint256(vm.load(address(SNAP), bytes32(uint256(STORAGE) + 1)))));
        console2.log("legacyPauser", legacy);
        address[] memory p = SNAP.pausers();
        address[] memory r = SNAP.redeemers();
        assertEq(p.length, 1);
        assertEq(r.length, 1);
    }

    // ---------- 2. a sale never pays above feed price minus discount ----------
    function testFuzz_sellPaysAtMostFeedMinusDiscount(uint256 amt) public {
        uint256 maxIn = SNAP.maxAmountIn(MTBILL);
        amt = bound(amt, 1e12, maxIn);
        (uint256 p,) = _price();
        Asset memory a = SNAP.assets(MTBILL);
        uint256 valueBefore = _snapValue();
        uint256 expBefore = a.exposure;
        uint256 accBefore = SNAP.accounted(MTBILL);

        _fund(seller, amt);
        vm.prank(seller, seller);
        uint256 out = SNAP.sell(MTBILL, amt, 0);

        // exact formula: amt * p * 1e6 * (BPS-d) / (1e8 * 1e18 * BPS)
        uint256 expected = (amt * (p * 1e6) * (10_000 - a.discountBps)) / (1e8 * 1e18 * 10_000);
        assertEq(out, expected, "formula");
        assertEq(USDC.balanceOf(seller), out, "paid");
        // never above the fair (feed) value minus the discount: out * 1e26 * BPS <= amt * p*1e6 * (BPS-d)
        assertLe(out * 1e26 * 10_000, amt * p * 1e6 * (10_000 - a.discountBps), "overpay");
        // SNAP's vault value falls by at least what it paid (vault rounds against the withdrawer)
        assertGe(valueBefore - _snapValue() + 1, out, "vault value");
        assertEq(SNAP.assets(MTBILL).exposure, expBefore + amt, "exposure");
        assertEq(SNAP.accounted(MTBILL), accBefore + amt, "accounted");
    }

    /// Splitting a sale into many small ones never pays more than one sale of the sum.
    function testFuzz_splitSalesNoGain(uint256 amt, uint256 parts) public {
        parts = bound(parts, 2, 20);
        amt = bound(amt, 1e12 * parts, SNAP.maxAmountIn(MTBILL) / 2);
        uint256 snap = vm.snapshot();
        _fund(seller, amt);
        vm.prank(seller, seller);
        uint256 whole = SNAP.sell(MTBILL, amt, 0);
        vm.revertTo(snap);

        _fund(seller, amt);
        uint256 sum;
        uint256 chunk = amt / parts;
        for (uint256 i; i < parts; i++) {
            uint256 c = i + 1 == parts ? amt - chunk * (parts - 1) : chunk;
            vm.prank(seller, seller);
            sum += SNAP.sell(MTBILL, c, 0);
        }
        assertLe(sum, whole, "split gains");
    }

    /// The whole quoted capacity can actually be sold (no stuck liquidity) and the capacity is
    /// bounded by what SNAP owns in the vault.
    function test_sellMaxAmountIn() public {
        uint256 maxIn = SNAP.maxAmountIn(MTBILL);
        uint256 valueBefore = _snapValue();
        _fund(seller, maxIn);
        vm.prank(seller, seller);
        uint256 out = SNAP.sell(MTBILL, maxIn, 0);
        console2.log("maxIn", maxIn, "paid", out);
        console2.log("SNAP vault value before/after", valueBefore, _snapValue());
        assertLe(out, valueBefore);
        assertEq(SNAP.maxAmountIn(MTBILL) < 1e18, true, "capacity used up");
    }

    // ---------- 3. safeguards ----------
    function test_guard_paused() public {
        vm.prank(owner);
        SNAP.pause();
        _sellExpectRevert(bytes("PAUSED"), 10e18);
    }

    function test_guard_staleFeed() public {
        (, uint256 u) = _price();
        vm.warp(u + SNAP.assets(MTBILL).maxAge + 1);
        // keep the stable feed fresh so only the RWA feed staleness is tested
        _mockFeed(STABLE_FEED, 1e8, block.timestamp);
        _sellExpectRevert(bytes("BAD_PRICE"), 10e18);
    }

    function test_guard_futureTimestampFeed() public {
        _mockFeed(FEED, 1.08e8, block.timestamp + 1);
        _sellExpectRevert(bytes("BAD_PRICE"), 10e18);
    }

    function test_guard_maxPriceBoundary() public {
        Asset memory a = SNAP.assets(MTBILL);
        // exactly at the cap: allowed
        _mockFeed(FEED, int256(a.maxPrice * 100), block.timestamp);
        _fund(seller, 10e18);
        vm.prank(seller, seller);
        SNAP.sell(MTBILL, 10e18, 0);
        // one feed unit above the cap: refused (ceil rounding, REDS-7 fix)
        _mockFeed(FEED, int256(a.maxPrice * 100 + 1), block.timestamp);
        _sellExpectRevert(bytes("BAD_PRICE"), 10e18);
    }

    function test_guard_minPriceBoundary() public {
        Asset memory a = SNAP.assets(MTBILL);
        _mockFeed(FEED, int256(a.minPrice * 100), block.timestamp);
        _fund(seller, 10e18);
        vm.prank(seller, seller);
        SNAP.sell(MTBILL, 10e18, 0);
        _mockFeed(FEED, int256(a.minPrice * 100 - 1), block.timestamp);
        _sellExpectRevert(bytes("BAD_PRICE"), 10e18);
    }

    function test_guard_negativeAndZeroPrice() public {
        _mockFeed(FEED, 0, block.timestamp);
        _sellExpectRevert(bytes("BAD_PRICE"), 10e18);
        _mockFeed(FEED, -1, block.timestamp);
        _sellExpectRevert(bytes("BAD_PRICE"), 10e18);
    }

    function test_guard_depeg() public {
        (, int256 sp,, uint256 su,) = IFeed(STABLE_FEED).latestRoundData();
        uint256 par = 10 ** IFeed(STABLE_FEED).decimals();
        console2.log("stable price", uint256(sp), su);
        _mockFeed(STABLE_FEED, int256(par * 9970 / 10_000), block.timestamp); // -30 bps > 25 bps
        _sellExpectRevert(bytes("DEPEG"), 10e18);
        _mockFeed(STABLE_FEED, int256(par * 10_030 / 10_000), block.timestamp);
        _sellExpectRevert(bytes("DEPEG"), 10e18);
        // stale stable feed fails closed
        vm.clearMockedCalls();
        vm.warp(su + 108_001);
        _mockFeed(FEED, 1.08e8, block.timestamp);
        _sellExpectRevert(bytes("DEPEG"), 10e18);
    }

    function test_guard_maxExposure() public {
        Asset memory a = SNAP.assets(MTBILL);
        vm.prank(owner);
        SNAP.setMaxExposure(MTBILL, a.exposure + 10e18);
        _fund(seller, 11e18);
        vm.prank(seller, seller);
        vm.expectRevert(bytes("MAX_EXPOSURE"));
        SNAP.sell(MTBILL, 11e18, 0);
        vm.prank(seller, seller);
        SNAP.sell(MTBILL, 10e18, 0); // exactly to the cap is fine
    }

    function test_guard_sanctions() public {
        vm.mockCall(SANCTIONS, abi.encodeWithSelector(ISanctions.isSanctioned.selector, seller), abi.encode(true));
        _sellExpectRevert(bytes("SANCTIONED"), 10e18);
    }

    function test_guard_minOut() public {
        uint256 q = SNAP.quote(MTBILL, 10e18);
        _fund(seller, 10e18);
        vm.prank(seller, seller);
        vm.expectRevert(bytes("MIN_OUT"));
        SNAP.sell(MTBILL, 10e18, q + 1);
    }

    function test_guard_dustSaleZeroOut() public {
        _sellExpectRevert(bytes("ZERO_OUT"), 1);
    }

    // ---------- 4. surplus RWA on SNAP cannot be sold by a non-filler ----------
    function test_surplusNotSellableByPublic() public {
        // a donation leaves balance > accounted
        deal(MTBILL, address(SNAP), IERC20(MTBILL).balanceOf(address(SNAP)) + 100e18);
        assertFalse(SNAP.isFiller(attacker));
        vm.prank(attacker, attacker);
        vm.expectRevert(bytes("NOT_FILLER"));
        SNAP.sellReceived(MTBILL, 100e18, 0);
        // sell() must still pull the full amount from the caller: paying with 0 tokens fails
        vm.prank(attacker, attacker);
        vm.expectRevert();
        SNAP.sell(MTBILL, 100e18, 0);
    }

    // ---------- 5. access control (no one but the owner/pauser) ----------
    function test_access_nonOwner() public {
        address[] memory callers = new address[](3);
        callers[0] = attacker;
        callers[1] = SNAP.pausers()[0];
        callers[2] = SNAP.redeemers()[0];
        for (uint256 i; i < callers.length; i++) {
            address c = callers[i];
            vm.startPrank(c);
            vm.expectRevert();
            SNAP.upgradeToAndCall(address(0xdead), "");
            vm.expectRevert();
            SNAP.transferOwnership(c);
            vm.expectRevert();
            SNAP.acceptOwnership();
            vm.expectRevert();
            SNAP.initialize(c);
            vm.expectRevert();
            SNAP.setPauser(c, true);
            vm.expectRevert();
            SNAP.setRedeemer(c, true);
            vm.expectRevert();
            SNAP.setFiller(c, true);
            vm.expectRevert();
            SNAP.setMaxPrice(MTBILL, type(uint256).max);
            vm.expectRevert();
            SNAP.setMinPrice(MTBILL, 0);
            vm.expectRevert();
            SNAP.setDepegCheckDisabled(true);
            vm.expectRevert();
            SNAP.withdrawERC20(address(VAULT), c, 1);
            vm.expectRevert();
            SNAP.writeOff(MTBILL, address(1), 1);
            vm.stopPrank();
        }
        // pause by a stranger
        vm.prank(attacker);
        vm.expectRevert(bytes("NOT_PAUSER"));
        SNAP.pause();
        // the legacy pauser is no longer honoured
        address legacy = address(uint160(uint256(vm.load(address(SNAP), bytes32(uint256(STORAGE) + 1)))));
        if (legacy != address(0) && legacy != owner && legacy != SNAP.pausers()[0]) {
            vm.prank(legacy);
            vm.expectRevert(bytes("NOT_PAUSER"));
            SNAP.pause();
        }
        // pauser can pause but not unpause
        vm.prank(SNAP.pausers()[0]);
        SNAP.pause();
        vm.prank(SNAP.pausers()[0]);
        vm.expectRevert();
        SNAP.unpause();
        vm.prank(attacker);
        vm.expectRevert();
        SNAP.unpause();
        // renounce is disabled even for the owner
        vm.prank(owner);
        vm.expectRevert(bytes("NO_RENOUNCE"));
        SNAP.renounceOwnership();
    }

    function test_access_implementationLocked() public {
        ISnap impl = ISnap(IMPL);
        vm.startPrank(attacker);
        vm.expectRevert();
        impl.initialize(attacker);
        vm.expectRevert();
        impl.upgradeToAndCall(address(0xdead), "");
        vm.expectRevert();
        impl.pause();
        vm.stopPrank();
        assertEq(impl.owner(), address(0));
    }

    /// redeemer can only file what SNAP bought; it cannot move RWA or stable elsewhere.
    function test_redeemerCannotExtract() public {
        address r = SNAP.redeemers()[0];
        uint256 acc = SNAP.accounted(MTBILL);
        vm.startPrank(r);
        vm.expectRevert(bytes("EXCEEDS_ACCOUNTED"));
        SNAP.redeemAtMidas(MTBILL, acc + 1);
        vm.expectRevert();
        SNAP.withdrawERC20(MTBILL, r, 1);
        vm.expectRevert();
        SNAP.fundVault(1);
        vm.stopPrank();
    }
}

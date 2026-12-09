// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {MockERC20} from "../../setup/Mocks.sol";

/// @notice Local model of mainnet wstETH as seen by `WstEthRateOracle`.
/// @dev The deployed oracle reads exactly one thing, `wstETH.getStETHByWstETH(1e36)`, which on mainnet is
///      `stETH.getPooledEthByShares(x) = x * totalPooledEther / totalShares` (floor division). wstETH balances are
///      stETH shares, so that is the whole price path. This model keeps those two numbers and changes them the same
///      ways mainnet does:
///        - `applyReport`: the AccountingOracle report (about once per 24 h frame). A gain grows pooled ether and
///          mints fee shares to the treasury and node operators (10% protocol fee). A loss shrinks pooled ether and
///          mints no shares. Callers bound the size the way Lido's OracleReportSanityChecker does.
///        - `submit`: a stake. It mints `floor(eth * totalShares / totalPooledEther)` shares, so the rate creeps
///          up by rounding dust and never goes down.
///      The rate cannot move any other way inside a transaction. A donation to stETH is not counted (pooled ether
///      is tracked internally), and Lido V3 external-share mint/burn keeps the rate fixed up to rounding.
///      The token itself is a plain ERC20, so it is also the market's collateral token, as wstETH is on mainnet.
contract LidoWstEthModel is MockERC20 {
    uint256 public totalPooledEther;
    uint256 public totalShares;

    uint256 internal constant FEE_BPS = 1000; // 10% Lido protocol fee on rewards

    constructor(uint256 pooledEther_, uint256 shares_) MockERC20("Wrapped liquid staked Ether 2.0", "wstETH", 18) {
        totalPooledEther = pooledEther_;
        totalShares = shares_;
    }

    // ---- the only surface WstEthRateOracle touches ----

    function getStETHByWstETH(uint256 wstETHAmount) external view returns (uint256) {
        return wstETHAmount * totalPooledEther / totalShares;
    }

    // ---- convenience views (mirror mainnet wstETH) ----

    function getWstETHByStETH(uint256 stETHAmount) external view returns (uint256) {
        return stETHAmount * totalShares / totalPooledEther;
    }

    function stEthPerToken() external view returns (uint256) {
        return 1e18 * totalPooledEther / totalShares;
    }

    // ---- rate movers ----

    /// @notice Apply an AccountingOracle report with a signed change in pooled ether.
    function applyReport(int256 pooledDelta) external {
        if (pooledDelta >= 0) {
            uint256 rewards = uint256(pooledDelta);
            uint256 post = totalPooledEther + rewards;
            uint256 feeEther = rewards * FEE_BPS / 10_000;
            // Lido: sharesToMint = feeEther * totalShares / (postTotalPooledEther - feeEther)
            uint256 feeShares = post == feeEther ? 0 : feeEther * totalShares / (post - feeEther);
            totalPooledEther = post;
            totalShares += feeShares;
        } else {
            uint256 loss = uint256(-pooledDelta);
            require(loss < totalPooledEther, "loss exceeds pool");
            totalPooledEther -= loss;
        }
    }

    /// @notice Stake `eth`: shares minted floor-rounded, as `Lido._submit` does.
    function submit(uint256 eth) external {
        uint256 shares = eth * totalShares / totalPooledEther;
        totalPooledEther += eth;
        totalShares += shares;
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title TalentPoints
 * @notice A comprehensive points and rewards system for Talent Protocol.
 * Features an internal points system with claiming, transfers, staking,
 * user profiles, and announcements. All value is represented as internal
 * points (non-transferable to/from ETH).
 */
contract TalentPoints {
    /* -------------------------------------------------------------------------- */
    /*                                   STATE                                    */
    /* -------------------------------------------------------------------------- */

    address public owner;
    bool public paused;

    // Internal points mapping (behaves like an internal token/credit)
    mapping(address => uint256) public points;

    // Staking using internal points
    mapping(address => uint256) public staked;
    uint256 public totalStaked;

    // Daily claim cooldown
    mapping(address => uint256) public lastClaimAt;
    uint256 public claimAmount = 10;
    uint256 public claimCooldown = 1 days;
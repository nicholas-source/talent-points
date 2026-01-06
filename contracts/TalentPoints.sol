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

    // Example struct
    struct UserProfile {
        string username;
        uint256 createdAt;
        uint256 score;
    }

    mapping(address => UserProfile) public profiles;

    // Dynamic array example
    string[] public announcements;

    /* -------------------------------------------------------------------------- */
    /*                                    EVENTS                                   */
    /* -------------------------------------------------------------------------- */

    event PointsMinted(address indexed to, uint256 amount);
    event PointsClaimed(address indexed user, uint256 amount);
    event PointsTransferred(address indexed from, address indexed to, uint256 amount);
    event PointsStaked(address indexed user, uint256 amount);
    event PointsUnstaked(address indexed user, uint256 amount);
    event ProfileUpdated(address indexed user, string username);
    event AnnouncementAdded(string message);
    event Paused();
    event Unpaused();
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);
    /* -------------------------------------------------------------------------- */
    /*                                MODIFIERS                                    */
    /* -------------------------------------------------------------------------- */

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier notPaused() {
        require(!paused, "Contract paused");
        _;
    }

    /* -------------------------------------------------------------------------- */
    /*                                  INIT                                      */
    /* -------------------------------------------------------------------------- */

    constructor() {
        owner = msg.sender;
    }

    /* -------------------------------------------------------------------------- */
    /*                                OWNER ACTIONS                                */
    /* -------------------------------------------------------------------------- */

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Zero address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
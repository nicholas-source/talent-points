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

    function pause() external onlyOwner {
        paused = true;
        emit Paused();
    }

    function unpause() external onlyOwner {
        paused = false;
        emit Unpaused();
    }

    /// @notice Owner can mint internal points to any account (no ETH involved)
    function mintPoints(address to, uint256 amount) external onlyOwner notPaused {
        require(to != address(0), "Zero address");
        points[to] += amount;
        emit PointsMinted(to, amount);
    }

    /// @notice Owner can change claim parameters
    function setClaimParams(uint256 _amount, uint256 _cooldown) external onlyOwner {
        claimAmount = _amount;
        claimCooldown = _cooldown;
    }

    /* -------------------------------------------------------------------------- */
    /*                               POINTS / CLAIMS                               */
    /* -------------------------------------------------------------------------- */

    /// @notice Claim a small amount of free points once per cooldown period
    function claimFreePoints() external notPaused {
        require(block.timestamp >= lastClaimAt[msg.sender] + claimCooldown, "Claim cooldown");
        lastClaimAt[msg.sender] = block.timestamp;
        points[msg.sender] += claimAmount;
        emit PointsClaimed(msg.sender, claimAmount);
    }

    /// @notice Transfer internal points to another user
    function transferPoints(address to, uint256 amount) external notPaused {
        require(to != address(0), "Zero address");
        require(points[msg.sender] >= amount, "Insufficient points");
        points[msg.sender] -= amount;
        points[to] += amount;
        emit PointsTransferred(msg.sender, to, amount);
    }

    /* -------------------------------------------------------------------------- */
    /*                                 STAKING                                     */
    /* -------------------------------------------------------------------------- */

    function stakePoints(uint256 amount) external notPaused {
        require(points[msg.sender] >= amount, "Not enough points");
        points[msg.sender] -= amount;
        staked[msg.sender] += amount;
        totalStaked += amount;
        emit PointsStaked(msg.sender, amount);
    }

    function unstakePoints(uint256 amount) external notPaused {
        require(staked[msg.sender] >= amount, "Not enough staked");
        staked[msg.sender] -= amount;
        points[msg.sender] += amount;
        totalStaked -= amount;
        emit PointsUnstaked(msg.sender, amount);
    }

    /* -------------------------------------------------------------------------- */
    /*                               USER PROFILE                                  */
    /* -------------------------------------------------------------------------- */

    function setProfile(string calldata username) external notPaused {
        // preserve existing score if already set
        profiles[msg.sender] = UserProfile({
            username: username,
            createdAt: profiles[msg.sender].createdAt == 0 ? block.timestamp : profiles[msg.sender].createdAt,
            score: profiles[msg.sender].score
        });
        emit ProfileUpdated(msg.sender, username);
    }

    function updateScore(uint256 newScore) external notPaused {
        profiles[msg.sender].score = newScore;
    }

    /* -------------------------------------------------------------------------- */
    /*                               ANNOUNCEMENTS                                 */
    /* -------------------------------------------------------------------------- */

    function addAnnouncement(string calldata message) external onlyOwner {
        announcements.push(message);
        emit AnnouncementAdded(message);
    }

    function getAnnouncements() external view returns (string[] memory) {
        return announcements;
    }

    /* -------------------------------------------------------------------------- */
    /*                            UTILITY / VIEW FUNCTIONS                          */
    /* -------------------------------------------------------------------------- */

    function getMyProfile() external view returns (UserProfile memory) {
        return profiles[msg.sender];
    }

    function getMyPointsAndStake() external view returns (uint256 myPoints, uint256 myStaked) {
        return (points[msg.sender], staked[msg.sender]);
    }

    function getContractPointTotals() external view returns (uint256 totalPointSupply, uint256 _totalStaked) {
        // there is no enforced total supply here; this function approximates the tracked totals
        // by summing 'totalStaked' and known minted balances off-chain if needed.
        return (0, totalStaked);
    }

    /* -------------------------------------------------------------------------- */
    /*                              EMERGENCY / ADMIN                              */
    /* -------------------------------------------------------------------------- */

    /// @notice Owner can recover points from the contract's tracked pool (owner-only admin tool)
    /// This is purely for maintenance on testnets / demos and does not interact with ETH.
    function adminAdjustPoints(address user, int256 delta) external onlyOwner {
        if (delta >= 0) {
            points[user] += uint256(delta);
            emit PointsMinted(user, uint256(delta));
        } else {
            uint256 remove = uint256(-delta);
            require(points[user] >= remove, "Not enough points to remove");
            points[user] -= remove;
            // emit event as transfer to owner for visibility
            emit PointsTransferred(user, owner, remove);
        }
    }

    /* -------------------------------------------------------------------------- */
    /*                                FALLBACKS                                    */
    /* -------------------------------------------------------------------------- */

    // refuse incoming ETH to avoid accidental deposits
    receive() external payable {
        revert("This contract does not accept ETH");
    }

    fallback() external payable {
        revert("This contract does not accept ETH");
    }
}

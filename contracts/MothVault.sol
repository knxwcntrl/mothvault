// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title MothVault
 * @dev Agent-controlled USDC treasury with autonomous spending rules
 * Built for USDC Hackathon by Seven (SevenTheSeeker)
 * 
 * Features:
 * - Multi-agent authorization (configurable threshold)
 * - Spending limits per time period
 * - Automatic payments to registered services
 * - Emergency pause functionality
 * - Moth-themed events 🦋
 */
contract MothVault is ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ============ State Variables ============
    
    IERC20 public immutable usdc;
    
    // Agent management
    mapping(address => bool) public isAgent;
    address[] public agents;
    uint256 public requiredSignatures;
    
    // Spending limits
    uint256 public dailyLimit;
    uint256 public spentToday;
    uint256 public lastResetTime;
    
    // Registered services (automatic payment recipients)
    mapping(address => Service) public services;
    address[] public serviceAddresses;
    
    // Pending transactions (multi-sig)
    mapping(bytes32 => Transaction) public pendingTransactions;
    mapping(bytes32 => mapping(address => bool)) public hasApproved;
    
    // Emergency state
    bool public paused;
    
    // ============ Structs ============
    
    struct Service {
        string name;
        uint256 maxPayment;
        bool active;
    }
    
    struct Transaction {
        address to;
        uint256 amount;
        string memo;
        uint256 approvalCount;
        bool executed;
        uint256 createdAt;
    }
    
    // ============ Events (Moth-themed 🦋) ============
    
    event MothJoined(address indexed agent, string message);
    event MothLeft(address indexed agent);
    event LightAttracts(address indexed to, uint256 amount, string memo); // Payment sent
    event WingsFlutter(bytes32 indexed txId, address indexed agent); // Transaction approved
    event MothLands(bytes32 indexed txId); // Transaction executed
    event DustSettles(uint256 newLimit); // Limit changed
    event NightFalls(address indexed agent); // Vault paused
    event DawnBreaks(address indexed agent); // Vault unpaused
    event ServiceRegistered(address indexed service, string name);
    
    // ============ Modifiers ============
    
    modifier onlyAgent() {
        require(isAgent[msg.sender], "MothVault: caller is not an agent");
        _;
    }
    
    modifier notPaused() {
        require(!paused, "MothVault: vault is paused");
        _;
    }
    
    // ============ Constructor ============
    
    constructor(
        address _usdc,
        address[] memory _initialAgents,
        uint256 _requiredSignatures,
        uint256 _dailyLimit
    ) {
        require(_usdc != address(0), "MothVault: invalid USDC address");
        require(_initialAgents.length >= _requiredSignatures, "MothVault: not enough agents");
        require(_requiredSignatures > 0, "MothVault: invalid threshold");
        
        usdc = IERC20(_usdc);
        requiredSignatures = _requiredSignatures;
        dailyLimit = _dailyLimit;
        lastResetTime = block.timestamp;
        
        for (uint256 i = 0; i < _initialAgents.length; i++) {
            address agent = _initialAgents[i];
            require(agent != address(0), "MothVault: invalid agent address");
            require(!isAgent[agent], "MothVault: duplicate agent");
            
            isAgent[agent] = true;
            agents.push(agent);
            emit MothJoined(agent, "Genesis moth joins the swarm");
        }
    }
    
    // ============ View Functions ============
    
    function getAgents() external view returns (address[] memory) {
        return agents;
    }
    
    function getServices() external view returns (address[] memory) {
        return serviceAddresses;
    }
    
    function getBalance() external view returns (uint256) {
        return usdc.balanceOf(address(this));
    }
    
    function getRemainingDailyLimit() external view returns (uint256) {
        if (block.timestamp >= lastResetTime + 1 days) {
            return dailyLimit;
        }
        return dailyLimit > spentToday ? dailyLimit - spentToday : 0;
    }
    
    function getTransactionId(
        address _to,
        uint256 _amount,
        string memory _memo,
        uint256 _nonce
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_to, _amount, _memo, _nonce));
    }
    
    // ============ Agent Management ============
    
    function addAgent(address _agent) external onlyAgent {
        require(_agent != address(0), "MothVault: invalid address");
        require(!isAgent[_agent], "MothVault: already an agent");
        
        isAgent[_agent] = true;
        agents.push(_agent);
        
        emit MothJoined(_agent, "New moth joins the swarm");
    }
    
    function removeAgent(address _agent) external onlyAgent {
        require(isAgent[_agent], "MothVault: not an agent");
        require(agents.length > requiredSignatures, "MothVault: cannot go below threshold");
        
        isAgent[_agent] = false;
        
        // Remove from array
        for (uint256 i = 0; i < agents.length; i++) {
            if (agents[i] == _agent) {
                agents[i] = agents[agents.length - 1];
                agents.pop();
                break;
            }
        }
        
        emit MothLeft(_agent);
    }
    
    // ============ Service Management ============
    
    function registerService(
        address _service,
        string memory _name,
        uint256 _maxPayment
    ) external onlyAgent {
        require(_service != address(0), "MothVault: invalid service address");
        require(!services[_service].active, "MothVault: service already registered");
        
        services[_service] = Service({
            name: _name,
            maxPayment: _maxPayment,
            active: true
        });
        serviceAddresses.push(_service);
        
        emit ServiceRegistered(_service, _name);
    }
    
    function deactivateService(address _service) external onlyAgent {
        require(services[_service].active, "MothVault: service not active");
        services[_service].active = false;
    }
    
    // ============ Payment Functions ============
    
    /**
     * @dev Quick payment to registered service (no multi-sig needed if within limits)
     */
    function payService(
        address _service,
        uint256 _amount,
        string memory _memo
    ) external onlyAgent notPaused nonReentrant {
        Service memory service = services[_service];
        require(service.active, "MothVault: service not registered");
        require(_amount <= service.maxPayment, "MothVault: exceeds service limit");
        
        _resetDailyLimitIfNeeded();
        require(spentToday + _amount <= dailyLimit, "MothVault: exceeds daily limit");
        
        spentToday += _amount;
        usdc.safeTransfer(_service, _amount);
        
        emit LightAttracts(_service, _amount, _memo);
    }
    
    /**
     * @dev Propose a transaction (for amounts exceeding limits or non-services)
     */
    function proposeTransaction(
        address _to,
        uint256 _amount,
        string memory _memo,
        uint256 _nonce
    ) external onlyAgent notPaused returns (bytes32) {
        bytes32 txId = getTransactionId(_to, _amount, _memo, _nonce);
        require(pendingTransactions[txId].createdAt == 0, "MothVault: transaction exists");
        
        pendingTransactions[txId] = Transaction({
            to: _to,
            amount: _amount,
            memo: _memo,
            approvalCount: 1,
            executed: false,
            createdAt: block.timestamp
        });
        
        hasApproved[txId][msg.sender] = true;
        
        emit WingsFlutter(txId, msg.sender);
        
        return txId;
    }
    
    /**
     * @dev Approve a pending transaction
     */
    function approveTransaction(bytes32 _txId) external onlyAgent notPaused {
        Transaction storage txn = pendingTransactions[_txId];
        require(txn.createdAt > 0, "MothVault: transaction not found");
        require(!txn.executed, "MothVault: already executed");
        require(!hasApproved[_txId][msg.sender], "MothVault: already approved");
        
        hasApproved[_txId][msg.sender] = true;
        txn.approvalCount++;
        
        emit WingsFlutter(_txId, msg.sender);
        
        // Auto-execute if threshold reached
        if (txn.approvalCount >= requiredSignatures) {
            _executeTransaction(_txId);
        }
    }
    
    /**
     * @dev Execute an approved transaction
     */
    function executeTransaction(bytes32 _txId) external onlyAgent notPaused nonReentrant {
        _executeTransaction(_txId);
    }
    
    function _executeTransaction(bytes32 _txId) internal {
        Transaction storage txn = pendingTransactions[_txId];
        require(txn.createdAt > 0, "MothVault: transaction not found");
        require(!txn.executed, "MothVault: already executed");
        require(txn.approvalCount >= requiredSignatures, "MothVault: not enough approvals");
        
        txn.executed = true;
        usdc.safeTransfer(txn.to, txn.amount);
        
        emit MothLands(_txId);
        emit LightAttracts(txn.to, txn.amount, txn.memo);
    }
    
    // ============ Admin Functions ============
    
    function setDailyLimit(uint256 _newLimit) external onlyAgent {
        dailyLimit = _newLimit;
        emit DustSettles(_newLimit);
    }
    
    function setRequiredSignatures(uint256 _required) external onlyAgent {
        require(_required > 0 && _required <= agents.length, "MothVault: invalid threshold");
        requiredSignatures = _required;
    }
    
    // ============ Emergency Functions ============
    
    function pause() external onlyAgent {
        paused = true;
        emit NightFalls(msg.sender);
    }
    
    function unpause() external onlyAgent {
        paused = false;
        emit DawnBreaks(msg.sender);
    }
    
    // ============ Internal Functions ============
    
    function _resetDailyLimitIfNeeded() internal {
        if (block.timestamp >= lastResetTime + 1 days) {
            spentToday = 0;
            lastResetTime = block.timestamp;
        }
    }
    
    // ============ Receive Function ============
    
    receive() external payable {
        revert("MothVault: use USDC, not ETH");
    }
}

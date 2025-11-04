// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";

contract LoyaltyProgram is Ownable {
    struct Merchant {
        address merchantAddress;
        string name;
        string category;
        uint256 pointMultiplier;
        bool isActive;
        uint256 totalCustomers;
    }

    struct Customer {
        address customerAddress;
        uint256 totalPoints;
        uint256 totalSpent;
        uint256 tier;
        bool isRegistered;
    }

    struct Transaction {
        uint256 id;
        address customer;
        address merchant;
        uint256 amount;
        uint256 pointsEarned;
        uint256 timestamp;
        string description;
    }

    mapping(address => Merchant) public merchants;
    mapping(address => Customer) public customers;
    mapping(uint256 => Transaction) public transactions;
    mapping(address => uint256[]) public customerTransactions;
    mapping(address => uint256[]) public merchantTransactions;
    
    uint256 public transactionCount;
    uint256 public constant TIER_1_THRESHOLD = 1000;
    uint256 public constant TIER_2_THRESHOLD = 5000;
    uint256 public constant TIER_3_THRESHOLD = 10000;

    event MerchantRegistered(address indexed merchant, string name, string category);
    event CustomerRegistered(address indexed customer);
    event PointsEarned(address indexed customer, address indexed merchant, uint256 points, uint256 amount);
    event PointsRedeemed(address indexed customer, address indexed merchant, uint256 points);
    event TierUpgraded(address indexed customer, uint256 newTier);

    constructor() Ownable(msg.sender) {}

    function registerMerchant(
        string memory name,
        string memory category,
        uint256 pointMultiplier
    ) external {
        require(!merchants[msg.sender].isActive, "Already registered");
        require(bytes(name).length > 0, "Name required");
        require(pointMultiplier > 0, "Point multiplier must be greater than 0");

        merchants[msg.sender] = Merchant({
            merchantAddress: msg.sender,
            name: name,
            category: category,
            pointMultiplier: pointMultiplier,
            isActive: true,
            totalCustomers: 0
        });

        emit MerchantRegistered(msg.sender, name, category);
    }

    function registerCustomer() external {
        require(!customers[msg.sender].isRegistered, "Already registered");

        customers[msg.sender] = Customer({
            customerAddress: msg.sender,
            totalPoints: 0,
            totalSpent: 0,
            tier: 1,
            isRegistered: true
        });

        emit CustomerRegistered(msg.sender);
    }

    function recordTransaction(
        address customer,
        uint256 amount,
        string memory description
    ) external {
        require(merchants[msg.sender].isActive, "Merchant not active");
        require(customers[customer].isRegistered, "Customer not registered");
        require(amount > 0, "Amount must be greater than 0");

        transactionCount++;
        
        uint256 pointsEarned = (amount * merchants[msg.sender].pointMultiplier) / 100;
        
        transactions[transactionCount] = Transaction({
            id: transactionCount,
            customer: customer,
            merchant: msg.sender,
            amount: amount,
            pointsEarned: pointsEarned,
            timestamp: block.timestamp,
            description: description
        });

        // Update customer data
        customers[customer].totalPoints += pointsEarned;
        customers[customer].totalSpent += amount;

        // Update merchant data
        merchants[msg.sender].totalCustomers++;

        customerTransactions[customer].push(transactionCount);
        merchantTransactions[msg.sender].push(transactionCount);

        // Check for tier upgrade
        uint256 newTier = calculateTier(customers[customer].totalSpent);
        if (newTier > customers[customer].tier) {
            customers[customer].tier = newTier;
            emit TierUpgraded(customer, newTier);
        }

        emit PointsEarned(customer, msg.sender, pointsEarned, amount);
    }

    function redeemPoints(address customer, uint256 points) external {
        require(merchants[msg.sender].isActive, "Merchant not active");
        require(customers[customer].isRegistered, "Customer not registered");
        require(customers[customer].totalPoints >= points, "Insufficient points");

        customers[customer].totalPoints -= points;

        emit PointsRedeemed(customer, msg.sender, points);
    }

    function calculateTier(uint256 totalSpent) internal pure returns (uint256) {
        if (totalSpent >= TIER_3_THRESHOLD) return 3;
        if (totalSpent >= TIER_2_THRESHOLD) return 2;
        return 1;
    }

    function getMerchant(address merchant) external view returns (
        address merchantAddress,
        string memory name,
        string memory category,
        uint256 pointMultiplier,
        bool isActive,
        uint256 totalCustomers
    ) {
        Merchant storage m = merchants[merchant];
        return (
            m.merchantAddress,
            m.name,
            m.category,
            m.pointMultiplier,
            m.isActive,
            m.totalCustomers
        );
    }

    function getCustomer(address customer) external view returns (
        address customerAddress,
        uint256 totalPoints,
        uint256 totalSpent,
        uint256 tier,
        bool isRegistered
    ) {
        Customer storage c = customers[customer];
        return (
            c.customerAddress,
            c.totalPoints,
            c.totalSpent,
            c.tier,
            c.isRegistered
        );
    }

    function getTransaction(uint256 transactionId) external view returns (
        uint256 id,
        address customer,
        address merchant,
        uint256 amount,
        uint256 pointsEarned,
        uint256 timestamp,
        string memory description
    ) {
        Transaction storage t = transactions[transactionId];
        return (
            t.id,
            t.customer,
            t.merchant,
            t.amount,
            t.pointsEarned,
            t.timestamp,
            t.description
        );
    }

    function getCustomerTransactions(address customer) external view returns (uint256[] memory) {
        return customerTransactions[customer];
    }

    function getMerchantTransactions(address merchant) external view returns (uint256[] memory) {
        return merchantTransactions[merchant];
    }

    function getTotalTransactions() external view returns (uint256) {
        return transactionCount;
    }
}

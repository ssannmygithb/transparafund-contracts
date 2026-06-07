// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract TransparaFund {
    address public admin; 
    uint256 public numCampaigns;

    struct Proposal {
        string description;
        uint256 amount;
        address payable recipient;
        bool isCompleted;
        uint256 approvalCount;
        mapping(address => bool) hasVoted;
    }

    struct Campaign {
        address manager;
        string title;
        uint256 targetAmount;
        uint256 deadline;
        uint256 totalCollected;
        uint256 donorsCount;
        mapping(address => uint256) donations;
        uint256 numProposals;
        mapping(uint256 => Proposal) proposals;
    }

    mapping(uint256 => Campaign) public campaigns;

    // Ditambahkan modifier agar fungsi admin bisa terdeteksi dan digunakan
    modifier onlyAdmin() {
        require(msg.sender == admin, "Hanya admin platform yang dapat melakukan ini");
        _;
    }

    // Constructor sekarang menerima parameter alamat secara eksplisit
    constructor(address _initAdmin) {
        require(_initAdmin != address(0), "Alamat admin tidak boleh kosong");
        admin = _initAdmin; 
        numCampaigns = 0;
    }

    // Fungsi tambahan khusus admin untuk mengubah kepemilikan admin jika diperlukan
    function ubahAdmin(address _newAdmin) public onlyAdmin {
        require(_newAdmin != address(0), "Alamat baru tidak valid");
        admin = _newAdmin;
    }

    // 1. Bebas Bikin Kampanye
    function buatKampanye(string memory _title, uint256 _targetAmount, uint256 _durationInDays) public {
        Campaign storage newCampaign = campaigns[numCampaigns++];
        newCampaign.manager = msg.sender;
        newCampaign.title = _title;
        newCampaign.targetAmount = _targetAmount;
        newCampaign.deadline = block.timestamp + (_durationInDays * 1 days);
        newCampaign.totalCollected = 0;
        newCampaign.donorsCount = 0;
        newCampaign.numProposals = 0;
    }

    // 2. Uang Terkunci Aman
    function donasi(uint256 _campaignId) public payable {
        Campaign storage campaign = campaigns[_campaignId];
        require(block.timestamp < campaign.deadline, "Kampanye sudah berakhir");
        require(msg.value > 0, "Donasi harus lebih dari 0");

        if (campaign.donations[msg.sender] == 0) {
            campaign.donorsCount++;
        }
        
        campaign.donations[msg.sender] += msg.value;
        campaign.totalCollected += msg.value;
    }

    // 3. Sistem Voting Pencairan: Buat Proposal
    function buatProposal(uint256 _campaignId, string memory _description, uint256 _amount, address payable _recipient) public {
        Campaign storage campaign = campaigns[_campaignId];
        require(msg.sender == campaign.manager, "Hanya pengelola yang bisa membuat proposal");
        require(_amount <= campaign.totalCollected, "Dana tidak mencukupi");

        Proposal storage newProposal = campaign.proposals[campaign.numProposals++];
        newProposal.description = _description;
        newProposal.amount = _amount;
        newProposal.recipient = _recipient;
        newProposal.isCompleted = false;
        newProposal.approvalCount = 0;
    }

    // 3. Sistem Voting Pencairan: Setujui Proposal
    function setujuiProposal(uint256 _campaignId, uint256 _proposalId) public {
        Campaign storage campaign = campaigns[_campaignId];
        Proposal storage proposal = campaign.proposals[_proposalId];

        require(campaign.donations[msg.sender] > 0, "Anda bukan donatur");
        require(!proposal.hasVoted[msg.sender], "Anda sudah melakukan voting");

        proposal.hasVoted[msg.sender] = true;
        proposal.approvalCount++;
    }

    // 4. Cair Hanya Jika Mayoritas Setuju (>50%)
    function cairkanDana(uint256 _campaignId, uint256 _proposalId) public {
        Campaign storage campaign = campaigns[_campaignId];
        Proposal storage proposal = campaign.proposals[_proposalId];

        require(msg.sender == campaign.manager, "Hanya pengelola yang bisa mencairkan");
        require(!proposal.isCompleted, "Proposal ini sudah dicairkan");
        require(proposal.approvalCount > (campaign.donorsCount / 2), "Mayoritas donatur belum setuju");

        proposal.isCompleted = true;
        (bool success, ) = proposal.recipient.call{value: proposal.amount}("");
        require(success, "Gagal mengirimkan pencairan dana");
    }

    // 5. Garansi Uang Kembali
    function tarikKembaliDana(uint256 _campaignId) public {
        Campaign storage campaign = campaigns[_campaignId];
        
        require(block.timestamp >= campaign.deadline, "Kampanye belum berakhir");
        require(campaign.totalCollected < campaign.targetAmount, "Target dana tercapai, tidak bisa refund");
        
        uint256 donatedAmount = campaign.donations[msg.sender];
        require(donatedAmount > 0, "Anda tidak memiliki dana untuk ditarik");

        campaign.donations[msg.sender] = 0;
        campaign.totalCollected -= donatedAmount;
        campaign.donorsCount--;

        (bool success, ) = payable(msg.sender).call{value: donatedAmount}("");
        require(success, "Gagal mengembalikan dana refund");
    }

    // 6. Fungsi Pembaca Detail Proposal untuk Frontend
    function getProposal(uint256 _campaignId, uint256 _proposalId) 
        public 
        view 
        returns (
            string memory description,
            uint256 amount,
            address recipient,
            bool isCompleted,
            uint256 approvalCount
        ) 
    {
        Campaign storage campaign = campaigns[_campaignId];
        Proposal storage proposal = campaign.proposals[_proposalId];

        return (
            proposal.description,
            proposal.amount,
            proposal.recipient,
            proposal.isCompleted,
            proposal.approvalCount
        );
    }
}
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract HalalCertification {

    address public owner;
    uint256 private productCounter;

    mapping(uint256 => Product) public products;
    mapping(string => HalalCertificate) public certificates;
    mapping(address => bool) public authorizedIssuers;
    mapping(uint256 => string[]) private productCertHistory;

    enum CertificateStatus { Pending, Active, Expired, Revoked }

    struct Product {
        uint256 productId;
        address ownerAddress;
        string productName;
        string category;
        string description;
        uint256 registeredAt;
        bool isRegistered;
    }

    struct HalalCertificate {
        string certificateNumber;
        uint256 productId;
        string issuedBy;
        uint256 issuedAt;
        uint256 expiredAt;
        CertificateStatus status;
        string auditNotes;
    }

    event ProductRegistered(uint256 productId, address owner);
    event CertificateIssued(string certNo, uint256 productId);
    event StatusUpdated(string certNo, CertificateStatus newStatus);

    modifier onlyOwner() {
        require(msg.sender == owner, "Bukan owner kontrak");
        _;
    }

    modifier onlyAuthorized() {
        require(authorizedIssuers[msg.sender], "Bukan lembaga berwenang");
        _;
    }

    constructor() {
        owner = msg.sender;
        authorizedIssuers[msg.sender] = true;
    }

    // Tambahkan lembaga berwenang (BPJPH/MUI)
    function addAuthorizedIssuer(address _issuer) public onlyOwner {
        authorizedIssuers[_issuer] = true;
    }

    // UMKM mendaftarkan produk
    function registerProduct(
        string memory _name,
        string memory _category,
        string memory _description
    ) public returns (uint256) {
        productCounter++;
        products[productCounter] = Product({
            productId: productCounter,
            ownerAddress: msg.sender,
            productName: _name,
            category: _category,
            description: _description,
            registeredAt: block.timestamp,
            isRegistered: true
        });
        emit ProductRegistered(productCounter, msg.sender);
        return productCounter;
    }

    // BPJPH menerbitkan sertifikat halal
    function submitCertificate(
        string memory _certNo,
        uint256 _productId,
        uint256 _daysValid,
        string memory _issuedBy,
        string memory _auditNotes
    ) public onlyAuthorized {
        require(products[_productId].isRegistered, "Produk tidak ditemukan");
        certificates[_certNo] = HalalCertificate({
            certificateNumber: _certNo,
            productId: _productId,
            issuedBy: _issuedBy,
            issuedAt: block.timestamp,
            expiredAt: block.timestamp + (_daysValid * 1 days),
            status: CertificateStatus.Active,
            auditNotes: _auditNotes
        });
        productCertHistory[_productId].push(_certNo);
        emit CertificateIssued(_certNo, _productId);
    }

    // Konsumen memverifikasi sertifikat
    function verifyCertificate(string memory _certNo) public view returns (
        string memory productName,
        string memory issuedBy,
        uint256 issuedAt,
        uint256 expiredAt,
        CertificateStatus status
    ) {
        HalalCertificate memory cert = certificates[_certNo];
        Product memory prod = products[cert.productId];
        return (
            prod.productName,
            cert.issuedBy,
            cert.issuedAt,
            cert.expiredAt,
            cert.status
        );
    }

    // BPJPH update status sertifikat
    function updateStatus(
        string memory _certNo,
        CertificateStatus _status
    ) public onlyAuthorized {
        certificates[_certNo].status = _status;
        emit StatusUpdated(_certNo, _status);
    }

    // Ambil riwayat sertifikat produk
    function getCertificateHistory(
        uint256 _productId
    ) public view returns (string[] memory) {
        return productCertHistory[_productId];
    }
}
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title CertificateRegistry
/// @notice Stores immutable SHA-256 hashes of approved academic certificates on Ethereum Sepolia.
/// @dev Only hashes, timestamps, and revocation state are stored on-chain (no PII).
contract CertificateRegistry {
    address public owner;

    struct Cert {
        bytes32 dataHash;
        bytes32 fileHash;
        uint256 issuedAt;
        bool revoked;
        bool exists;
    }

    mapping(string => Cert) private certs;

    event CertificateStored(string indexed certId, bytes32 dataHash, bytes32 fileHash, uint256 issuedAt);
    event CertificateRevoked(string indexed certId, uint256 revokedAt);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only admin");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /// @notice Store hashes for a newly approved certificate. Cannot overwrite an existing entry.
    function storeCertificate(
        string calldata certId,
        bytes32 dataHash,
        bytes32 fileHash
    ) external onlyOwner {
        require(!certs[certId].exists, "Already stored");
        certs[certId] = Cert({
            dataHash: dataHash,
            fileHash: fileHash,
            issuedAt: block.timestamp,
            revoked: false,
            exists: true
        });
        emit CertificateStored(certId, dataHash, fileHash, block.timestamp);
    }

    /// @notice Permanently mark a previously stored certificate as revoked.
    function revokeCertificate(string calldata certId) external onlyOwner {
        require(certs[certId].exists, "Not found");
        require(!certs[certId].revoked, "Already revoked");
        certs[certId].revoked = true;
        emit CertificateRevoked(certId, block.timestamp);
    }

    /// @notice Read certificate hashes and status. Free view call (no gas).
    function getCertificate(string calldata certId)
        external
        view
        returns (
            bytes32 dataHash,
            bytes32 fileHash,
            uint256 issuedAt,
            bool revoked,
            bool exists
        )
    {
        Cert memory c = certs[certId];
        return (c.dataHash, c.fileHash, c.issuedAt, c.revoked, c.exists);
    }
}

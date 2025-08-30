// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC1155} from "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import {IVerifier} from "./Verifier.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

// we are allowing everyone with the correct answer to mint an NFT. And only the first one to guess correctly is the winner and gets the special NFT.
contract Panagram is ERC1155, Ownable {
    IVerifier private s_verifier;
    uint256 private constant ROUND_DURATION = 3 hours;
    uint256 private s_roundStartTime = 0;
    bytes32 private s_answer;
    uint256 private s_roundCount = 0;
    address private s_currentRoundWinner = address(0);
    // this may cause some bugs do need to check this out
    mapping(address => uint256) private s_lastCorrectlyGuessedRound;

    event Panagram_VerifierUpdated(address indexed newVerifier);
    event Panagram_WinnerSelected();
    event Panagram_RunnerUp();

    error Panagram_RequiredTimeNotPassedForRoundCompletion();
    error Panagram_WinnerNotSelected();
    error Panagram_UserAlreadySolvedTheRound();
    error Panagram_InvalidProof();
    error Panagram_RoundNotCreated();

    modifier roundCleared() {
        if (s_roundCount != 0) {
            if (block.timestamp < s_roundStartTime + ROUND_DURATION) {
                revert Panagram_RequiredTimeNotPassedForRoundCompletion();
            }
            if (s_currentRoundWinner == address(0)) {
                revert Panagram_WinnerNotSelected();
            }
        }
        _;
    }

    constructor(IVerifier _verifier)
        Ownable(msg.sender)
        ERC1155("ipfs://bafybeievnylvzvqbxai4cgyojfcygznvdkcfh7ubaorrwjtvwo4jg6reeu/{id}.json")
    {
        s_verifier = _verifier;
    }

    function makeGuess(bytes memory proof) external returns (bool) {
        if (s_roundCount == 0) revert Panagram_RoundNotCreated();
        if (s_lastCorrectlyGuessedRound[msg.sender] == s_roundCount) {
            revert Panagram_UserAlreadySolvedTheRound();
        }
        bytes32[] memory publicInputs = new bytes32[](2);
        publicInputs[0] = s_answer;
        publicInputs[1] = bytes32(uint256(uint160(msg.sender)));
        bool isValid = s_verifier.verify(proof, publicInputs);
        if (!isValid) revert Panagram_InvalidProof();
        s_lastCorrectlyGuessedRound[msg.sender] = s_roundCount;
        if (s_currentRoundWinner == address(0)) {
            s_currentRoundWinner = msg.sender;
            _mint(msg.sender, 0, 1, "");
            emit Panagram_WinnerSelected();
            return true;
        }
        _mint(msg.sender, 1, 1, "");
        return true;
    }

    function newRound(bytes32 _answer) external onlyOwner roundCleared {
        s_roundStartTime = block.timestamp;
        s_answer = _answer;
        s_roundCount += 1;
        s_currentRoundWinner = address(0);
    }

    function setVerifier(IVerifier _verifier) external onlyOwner {
        s_verifier = _verifier;
        emit Panagram_VerifierUpdated(address(_verifier));
    }
}

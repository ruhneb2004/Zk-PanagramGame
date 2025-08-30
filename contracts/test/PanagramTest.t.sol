// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {HonkVerifier, MODULUS} from "../src/Verifier.sol";
import {Panagram} from "../src/Panagram.sol";
import {Test, console} from "forge-std/Test.sol";

contract PanagramTest is Test {
    HonkVerifier verifier;
    Panagram panagram;
    bytes32 constant ANSWER =
        bytes32(uint256(keccak256(abi.encodePacked(bytes32(uint256(keccak256("benhur")) % MODULUS)))) % MODULUS);
    bytes32 constant GUESS = bytes32(uint256(keccak256("benhur")) % MODULUS);
    address user = makeAddr("user");
    address anotherUser = makeAddr("anotherUser");

    function setUp() external {
        verifier = new HonkVerifier();
        panagram = new Panagram(verifier);
        panagram.newRound(ANSWER);
    }

    function _createProof(bytes32 guess, bytes32 answer, address _sender) internal returns (bytes memory _proof) {
        string[] memory args = new string[](6);
        args[0] = "npx";
        args[1] = "tsx";
        args[2] = "jsScripts/proofGenerator.ts";
        args[3] = vm.toString(guess);
        args[4] = vm.toString(answer);
        args[5] = vm.toString(_sender);

        bytes memory encodedProof = vm.ffi(args);
        console.logBytes(encodedProof);
        _proof = abi.decode(encodedProof, (bytes));
        console.logBytes(_proof);
    }

    function testCorrectGuessPasses() external {
        vm.startPrank(user);
        bytes memory proof = _createProof(GUESS, ANSWER, user);
        (bool success) = panagram.makeGuess(proof);
        vm.stopPrank();
        require(success, "The correct guess should pass");
        require(panagram.balanceOf(user, 0) == 1, "User should have minted the first place NFT");
        require(panagram.balanceOf(user, 1) == 0, "User shouldnt have minted the runner up NFT");
        vm.stopPrank();

        vm.prank(user);
        vm.expectRevert();
        panagram.makeGuess(proof);
    }

    function testSecondRunnerUpGetHisCorrectNft() external {
        vm.startPrank(user);
        bytes memory proof = _createProof(GUESS, ANSWER, user);
        (bool success) = panagram.makeGuess(proof);
        vm.stopPrank();
        require(success, "The correct guess should pass");

        bytes memory proof2 = _createProof(GUESS, ANSWER, anotherUser);
        vm.prank(anotherUser);
        (bool success2) = panagram.makeGuess(proof2);
        require(success2, "The correct guess should pass");
        require(panagram.balanceOf(anotherUser, 0) == 0, "User should have not minted the first place NFT");
        require(panagram.balanceOf(anotherUser, 1) == 1, "User should have minted the runner up NFT");

        address user2 = makeAddr("user2");
        vm.prank(user2);
        vm.expectRevert();
        panagram.makeGuess(proof2);
    }

    function testIncorrectGuessFails() external {
        vm.startPrank(user);
        vm.expectRevert();
        panagram.makeGuess(hex"ab23");
        vm.stopPrank();
    }

    function testStartNewRoundWorks() external {
        vm.startPrank(user);
        bytes memory proof = _createProof(GUESS, ANSWER, user);
        (bool success) = panagram.makeGuess(proof);
        vm.stopPrank();
        require(success, "The correct guess should pass");

        vm.warp(block.timestamp + 3 hours + 1);
        bytes32 newAnswer =
            bytes32(uint256(keccak256(abi.encodePacked(bytes32(uint256(keccak256("alice")) % MODULUS)))) % MODULUS);
        panagram.newRound(newAnswer);

        bytes memory proof2 = _createProof((bytes32(uint256(keccak256("alice")) % MODULUS)), newAnswer, anotherUser);
        vm.prank(anotherUser);
        (bool success2) = panagram.makeGuess(proof2);
        require(success2, "The correct guess should pass");
        require(panagram.balanceOf(user, 0) == 1);
        require(panagram.balanceOf(anotherUser, 0) == 1);
    }
}

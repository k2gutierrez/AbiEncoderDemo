// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/**
 * @title Encoding contract - Practice - Cyfrin class
 * @author Carlos Gutiérrez
 * @notice This smart contract show uses of abi.encode
 */
contract Encoding {

    function combineStrings() public pure returns(string memory) {
        return string(abi.encodePacked("Hi Mom! ", "Miss you!"));
    }

    function encodeNumber() public pure returns(bytes memory) {
        bytes memory number = abi.encode(1);
        return number;
    }

    function encodeString() public pure returns(bytes memory) {
        bytes memory someString = abi.encode("Some String");
        return someString;
    }

    function encodeStringPacked() public pure returns(bytes memory) {
        bytes memory someString = abi.encodePacked("Some String");
        return someString;
    }

    function encodeStringBytes() public pure returns(bytes memory) {
        bytes memory someString = bytes("Some String");
        return someString;
    }

    function decodeString() public pure returns(string memory) {
        string memory someString = abi.decode(encodeString(), (string));
        return someString;
    }

    function multiEncode() public pure returns(bytes memory) {
        bytes memory someString = abi.encode("Some String", "It's bigger!");
        return someString;
    }

    function multiDecode() public pure returns(string memory, string memory) {
        (string memory somestring, string memory someOtherstring) = abi.decode(multiEncode(), (string, string));
        return (somestring, someOtherstring);
    }

    function multiEncodePacked() public pure returns(bytes memory) {
        bytes memory someString = abi.encodePacked("Some String", "It's bigger!");
        return someString;
    }

    // Does not work!!!
    function multiDecodePacked() public pure returns(string memory) {
        string memory somestring = abi.decode(multiEncodePacked(), (string));
        return somestring;
    }

    // Working solution for abi decode of abi encode packed
    function multiStringCastPacked() public pure returns(string memory) {
        string memory someString = string(multiEncodePacked());
        return someString;
    }

    // 1. ABI or name of the function and input types
    // 2. Contract address
    // How do we send a transaction that call functions with just the data
    // field populated?
    // how do we populate the data field?
    // call: How we call functions to change the state of the blockchain.
    // staticcall: This is how (at a low level) we do our "view", "pure" function calls

}
    
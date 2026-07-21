// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

// In order to call a function using only the data field of call, we nees to encode:
// the function name
// The parameters we want to add
// Down to a binary level

// Smart contract assigns each function a a function ID called function selector

// The "function selector" is the first 4 bytes of the function signature.
// The "function signature" is a string that defines the function name & parameters.

// EXAMPLE:
//  Function selector: 0xa9059cbb
//  Function signature: "transfer(address,uint256)"

/**
 * @title Call anything lesson - added as a class from Cyfrin
 * @author Carlos Gutiérrez
 * @notice Lesson learned form Cyfrin - i totally recommend this courses, they are top!
 */
contract CallAnything {
    
    address public s_someAddress;
    uint256 public s_someAmount;

    function transfer(address _someAddress, uint256 _someAmount) public {
        s_someAddress = _someAddress;
        s_someAmount = _someAmount;
    }

    function getSelectorOne() public pure returns(bytes4 selector) {
        selector = bytes4(keccak256(bytes("transfer(address,uint256)")));
    }

    function getDataToCallTransfer(address _someAddress, uint256 _amount) public pure returns(bytes memory) {
        return abi.encodeWithSelector(getSelectorOne(), _someAddress, _amount);
    }

    function callTransferFunctionDirectlyFirstExample(address _someAddress, uint256 _amount) public returns(bytes4, bool) {
        (bool success, bytes memory returnData) = address(this).call(
            getDataToCallTransfer(_someAddress, _amount)
        );
        return (bytes4(returnData), success);
    } 

    function callTransferFunctionDirectlySecondExample(address _someAddress, uint256 _amount) public returns(bytes4, bool) {
        (bool success, bytes memory returnData) = address(this).call(
            abi.encodeWithSelector(getSelectorOne(), _someAddress, _amount)
        );
        return (bytes4(returnData), success);
    } 

    function callTransferFunctionDirectlyUsingEncodeWithSignature(address _someAddress, uint256 _amount) public returns(bytes4, bool) {
        (bool success, bytes memory returnData) = address(this).call(
            abi.encodeWithSignature("transfer(address,uint256)", _someAddress, _amount)
        );
        return (bytes4(returnData), success);
    } 

}
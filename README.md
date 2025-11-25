# DiasporaLink Smart Contract

A Clarity smart contract built on the Stacks blockchain that enables emigrants to delegate credit to family members in their home countries.

## Overview

DiasporaLink solves the problem of financial support across borders by allowing emigrants to set up credit delegations for their family members. Family members can then use their allocated credit up to their limit, while emigrants maintain full control over the credit limits and delegation status.

## Features

- **Credit Delegation**: Emigrants can create credit delegations for multiple family members
- **Usage Tracking**: Automatic tracking of used and available credit
- **Flexible Management**: Increase limits, deactivate/reactivate delegations, and reset usage
- **Transparency**: All parties can view delegation details and available credit
- **Security**: Built-in safeguards prevent unauthorized access and invalid operations

## Contract Architecture

### Data Structures

**Delegations Map**
```clarity
{emigrant: principal, family-member: principal} -> {
  credit-limit: uint,
  used-credit: uint,
  active: bool
}
```

**Emigrant Totals Map**
```clarity
principal -> {total-allocated: uint}
```

### Error Codes

- `u100` - Owner only operation
- `u101` - Not authorized
- `u102` - Insufficient credit
- `u103` - Invalid amount
- `u104` - Delegation already exists
- `u105` - Delegation not found

## Functions

### Read-Only Functions

#### get-delegation
```clarity
(get-delegation (emigrant principal) (family-member principal))
```
Returns the delegation details between an emigrant and family member.

**Returns**: Optional delegation record with credit-limit, used-credit, and active status

#### get-available-credit
```clarity
(get-available-credit (emigrant principal) (family-member principal))
```
Calculates and returns the remaining available credit for a family member.

**Returns**: `(ok uint)` - Available credit amount

#### get-emigrant-total
```clarity
(get-emigrant-total (emigrant principal))
```
Returns the total amount of credit an emigrant has allocated across all delegations.

**Returns**: Record with total-allocated amount

#### is-contract-active
```clarity
(is-contract-active)
```
Checks if the contract is currently active and accepting transactions.

**Returns**: `(ok bool)` - Contract active status

### Public Functions

#### create-delegation
```clarity
(create-delegation (family-member principal) (credit-limit uint))
```
Creates a new credit delegation from the caller (emigrant) to a family member.

**Parameters**:
- `family-member` - Principal address of the family member
- `credit-limit` - Initial credit limit in micro-units

**Requirements**:
- Credit limit must be greater than 0
- Delegation must not already exist
- Emigrant cannot delegate to themselves
- Contract must be active

**Returns**: `(ok true)` on success

#### use-credit
```clarity
(use-credit (emigrant principal) (amount uint))
```
Allows a family member to use credit from their delegation.

**Parameters**:
- `emigrant` - Principal address of the emigrant who created the delegation
- `amount` - Amount of credit to use

**Requirements**:
- Delegation must exist and be active
- Amount must be greater than 0
- Sufficient available credit must remain
- Contract must be active

**Returns**: `(ok amount)` - Amount of credit used

#### increase-credit-limit
```clarity
(increase-credit-limit (family-member principal) (additional-credit uint))
```
Increases the credit limit for an existing delegation.

**Parameters**:
- `family-member` - Principal address of the family member
- `additional-credit` - Amount to add to current limit

**Requirements**:
- Delegation must exist
- Additional credit must be greater than 0
- Contract must be active

**Returns**: `(ok new-limit)` - New total credit limit

#### deactivate-delegation
```clarity
(deactivate-delegation (family-member principal))
```
Temporarily deactivates a delegation, preventing credit usage without removing the delegation.

**Parameters**:
- `family-member` - Principal address of the family member

**Requirements**:
- Delegation must exist
- Caller must be the emigrant who created the delegation

**Returns**: `(ok true)` on success

#### reactivate-delegation
```clarity
(reactivate-delegation (family-member principal))
```
Reactivates a previously deactivated delegation.

**Parameters**:
- `family-member` - Principal address of the family member

**Requirements**:
- Delegation must exist
- Caller must be the emigrant who created the delegation

**Returns**: `(ok true)` on success

#### reset-used-credit
```clarity
(reset-used-credit (family-member principal))
```
Resets the used credit counter to zero, effectively replenishing the available credit.

**Parameters**:
- `family-member` - Principal address of the family member

**Requirements**:
- Delegation must exist
- Caller must be the emigrant who created the delegation

**Returns**: `(ok true)` on success

#### toggle-contract-active
```clarity
(toggle-contract-active)
```
Admin function to pause or unpause the entire contract.

**Requirements**:
- Caller must be the contract owner

**Returns**: `(ok bool)` - New contract active status

## Usage Examples

### Creating a Delegation

An emigrant creates a delegation with a 1000 unit credit limit:

```clarity
(contract-call? .diaspora-link create-delegation 'SP2FAMILY123... u1000)
```

### Using Credit

A family member uses 100 units of their allocated credit:

```clarity
(contract-call? .diaspora-link use-credit 'SP2EMIGRANT456... u100)
```

### Checking Available Credit

Anyone can check the available credit:

```clarity
(contract-call? .diaspora-link get-available-credit 'SP2EMIGRANT456... 'SP2FAMILY123...)
```

### Increasing Credit Limit

An emigrant adds 500 more units to the delegation:

```clarity
(contract-call? .diaspora-link increase-credit-limit 'SP2FAMILY123... u500)
```

### Resetting Used Credit

An emigrant resets the usage counter for a new period:

```clarity
(contract-call? .diaspora-link reset-used-credit 'SP2FAMILY123...)
```

## Deployment

1. Install Clarinet CLI tool
2. Add the contract to your Clarinet project
3. Test the contract:
   ```bash
   clarinet test
   ```
4. Deploy to testnet:
   ```bash
   clarinet deploy --testnet
   ```
5. Deploy to mainnet:
   ```bash
   clarinet deploy --mainnet
   ```

## Security Considerations

- **Access Control**: Only emigrants can manage their own delegations
- **Input Validation**: All amounts must be greater than zero
- **State Checks**: Delegations must exist and be active for credit usage
- **Self-Delegation Prevention**: Users cannot delegate credit to themselves
- **Emergency Pause**: Contract owner can pause all operations if needed

## Testing

Create a test file to verify contract functionality:

```clarity
;; Test creating a delegation
(contract-call? .diaspora-link create-delegation 'ST1FAMILY u1000)

;; Test using credit
(as-contract (contract-call? .diaspora-link use-credit tx-sender u100))

;; Test checking available credit
(contract-call? .diaspora-link get-available-credit tx-sender 'ST1FAMILY)
```

## Use Cases

1. **Monthly Allowances**: Parents abroad send monthly credit to children for education expenses
2. **Emergency Funds**: Emigrants maintain emergency credit lines for family members
3. **Business Support**: Entrepreneurs support family-run businesses with flexible credit
4. **Shared Resources**: Multiple family members share credit from a single emigrant
5. **Gradual Support**: Credit limits can be adjusted based on needs and circumstances

## Limitations

- Credit is represented as numeric units and does not automatically convert to fiat or cryptocurrency
- No automatic repayment or billing functionality
- Delegations cannot be transferred between emigrants
- Used credit must be manually reset by the emigrant

## Future Enhancements

Potential improvements for future versions:

- Automatic credit replenishment on a schedule
- Multi-signature requirements for large credit amounts
- Integration with payment systems for automatic conversion
- Delegation transfer between emigrants
- Credit history and analytics
- Notification system for low credit balances

## License

This smart contract is provided as-is for educational and commercial use.

## Support

For questions, issues, or contributions, please open an issue in the project repository.

## Version

Current Version: 1.0.0
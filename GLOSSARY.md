# TT Fuel App

The mobile app owners and managers use to run their company's stations. Domain terms come from `../ttfuel-api/GLOSSARY.md`; this file adds only what the app needs on top.

## People

**Active**:
A user who is currently in service. Only active employees can be picked for a new sell; only active owners and managers can sign in.
_Avoid_: enabled, live

**Inactive**:
A user who is kept on record, with their past transactions, but is out of service.
_Avoid_: disabled, suspended, archived

**Deleted**:
A user or transaction removed from everyday lists. A deleted transaction can still be viewed when asked for, and its stock change has been reverted.
_Avoid_: removed, trashed, voided

## Money

These terms are missing from `../ttfuel-api/GLOSSARY.md` and are candidates to upstream.

**Company-level Expense**:
An expense tied to no station, belonging to the company as a whole. Only the owner sees or records one.
_Avoid_: company-wide, company-wide expense, general expense

**Current Cost**:
What the fuel a fuel tank holds right now cost to buy: each of its fuel lots' remaining liters at that lot's liter price.
_Avoid_: stock value, tank value, inventory value

**Revenue**:
The total amount of the sells in a period.
_Avoid_: income, sales, turnover

**Cost of Fuel Sold**:
What the fuel a sell took cost to buy, fixed from its fuel lot draws when the sell is recorded and never changed afterwards.
_Avoid_: COGS, fuel cost, purchase cost

**Gross Profit**:
Revenue minus Cost of Fuel Sold, counting only sells whose cost of fuel sold is known.
_Avoid_: margin, profit

**Net Profit**:
Gross profit minus the expenses in the same period. Only the owner sees it.
_Avoid_: profit, earnings, bottom line

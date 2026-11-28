@acceptance
@US-23
Feature: Account statement
  As a buyer
  I want to see what I paid and what I still owe for my lot
  So that I follow the progress of my payments

  Background:
    Given the published project "Los Pinos" asks for a minimum down payment of 10 %, charges an annual rate of 12.5 % and finances up to 60 months
    And its lot "N-01" is available at 45000
    And the buyer owns the lot "N-01" with a down payment of 4500 and 2 installments of 20250
    And a buyer is signed in

  Scenario: Amortization up to date
    Given the buyer paid 1 of the installments of the lot "N-01"
    When the buyer opens the account statement of the lot "N-01" of "Los Pinos"
    Then the statement shows "S/ 24,750.00" paid and "S/ 20,250.00" owed
    And the progress chart is filled to "55 %"

  Scenario: Lot paid in full
    Given the buyer paid 2 of the installments of the lot "N-01"
    When the buyer opens the account statement of the lot "N-01" of "Los Pinos"
    Then the statement reads "Liquidado"
    And the statement shows "S/ 45,000.00" paid and "S/ 0.00" owed
    And the progress chart is filled to "100 %"

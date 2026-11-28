@acceptance
@US-22
Feature: Preliminary agreement to the contract
  As a buyer
  I want to confirm that I read the digital contract
  So that the legal area knows I am ready for the final signature

  Background:
    Given the published project "Los Pinos" asks for a minimum down payment of 10 %, charges an annual rate of 12.5 % and finances up to 60 months
    And its lot "N-01" is available at 45000
    And a buyer is signed in
    And the buyer separated the lot "N-01" of "Los Pinos" with a down payment of "4500"
    And the back office issued the contract of the lot "N-01"
    And the buyer reloads the separation

  Scenario: Agreement timestamp
    When the buyer reads the contract to the end
    And the buyer agrees to the contract
    Then the agreement to the contract of the lot "N-01" is registered
    And the separation reads "Conformidad registrada el"

  Scenario: Reading before agreeing
    When the buyer opens the contract without reading it to the end
    Then the agreement cannot be checked yet
    And the buyer is told "Recorre el contrato hasta la última página para habilitar la conformidad."

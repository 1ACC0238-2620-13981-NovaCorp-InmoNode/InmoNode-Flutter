@acceptance
@US-21
Feature: Approved contract documents
  As a buyer
  I want to read and download my preliminary contract from my profile
  So that I know the terms of my purchase before signing

  Background:
    Given the published project "Los Pinos" asks for a minimum down payment of 10 %, charges an annual rate of 12.5 % and finances up to 60 months
    And its lot "N-01" is available at 45000
    And a buyer is signed in
    And the buyer separated the lot "N-01" of "Los Pinos" with a down payment of "4500"

  Scenario: Approved documents available
    Given the back office issued the contract of the lot "N-01"
    When the buyer reloads the separation
    Then the contract reads "Contrato emitido"
    And the contract can be read and downloaded

  Scenario: Contract not issued yet
    Given the back office verified the payment of the lot "N-01"
    When the buyer reloads the separation
    Then the contract reads "Contrato en elaboración"
    And the contract cannot be downloaded yet

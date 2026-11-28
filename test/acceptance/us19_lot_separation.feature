@acceptance
@US-19
Feature: Formal lot separation from the web
  As a buyer and investor
  I want to request the separation of a lot directly from the web
  So that I secure the lot while I pay its down payment

  Background:
    Given the published project "Los Pinos" asks for a minimum down payment of 10 %, charges an annual rate of 12.5 % and finances up to 60 months
    And its lot "N-01" is available at 45000
    And a buyer is signed in
    And the buyer chooses the lot "N-01" of "Los Pinos" to simulate
    And the buyer enters a down payment of "4500" and a term of 60 months
    And the buyer runs the simulation

  Scenario: Actions at the end of the simulation
    Then the simulation ends with the actions "Separar lote" and "Descargar cronograma en PDF"

  Scenario: Successful lot block
    When the buyer separates the lot
    Then the lot "N-01" is blocked for the buyer for 1 hour
    And the separation asks for the voucher of the down payment "S/ 4,500.00"

  Scenario: Lot taken by concurrency
    Given another buyer separates the lot "N-01" first
    When the buyer separates the lot
    Then the buyer is told "Otro comprador separó el lote N-01 hace un momento. Elige otro lote del proyecto."
    And the buyer goes back to the project "Los Pinos", where the lot "N-01" reads "En separación"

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

  Scenario: Buyer data on the first separation
    When the buyer asks to separate the lot
    Then the separation asks for the document, the full name, the phone and a photo of the document
    When the buyer confirms the separation
    Then the buyer is told "Ingresa los 8 dígitos de tu DNI."
    And the lot "N-01" is still available
    When the buyer enters the DNI "45678912", the name "Ana Quispe" and the phone "987654321"
    And the buyer confirms the separation
    Then the buyer is told "Adjunta una foto de tu documento de identidad."
    And the lot "N-01" is still available
    When the buyer attaches the photo "dni.png" of the document
    And the buyer confirms the separation
    Then the lot "N-01" is blocked for the buyer for 1 hour
    And the buyer data are registered as the DNI "45678912", the name "Ana Quispe" and the phone "987654321"

  Scenario: Buyer data filled in on the next separations
    Given the buyer registered the DNI "45678912", the name "Ana Quispe" and the phone "987654321" on an earlier separation
    When the buyer asks to separate the lot
    Then the separation shows the DNI "45678912", the name "Ana Quispe" and the phone "987654321"
    When the buyer confirms the separation
    Then the lot "N-01" is blocked for the buyer for 1 hour

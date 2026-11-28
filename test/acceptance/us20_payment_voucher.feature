@acceptance
@US-20
Feature: Payment voucher upload
  As a buyer
  I want to attach the voucher of my down payment transfer
  So that the back office verifies it and my separation holds

  Background:
    Given the published project "Los Pinos" asks for a minimum down payment of 10 %, charges an annual rate of 12.5 % and finances up to 60 months
    And its lot "N-01" is available at 45000
    And a buyer is signed in
    And the buyer separated the lot "N-01" of "Los Pinos" with a down payment of "4500"

  Scenario: Evidence received
    When the buyer attaches the voucher "transferencia.pdf" of 1200 KB
    And the buyer enters an amount of "4,500.00", the operation code "OP-778899" and the date of today
    And the buyer sends the voucher
    Then the separation reads "Comprobante en verificación"
    And the voucher of "S/ 4,500.00" is listed as "En verificación"
    And the lot "N-01" waits for the financial verification

  Scenario: Invalid file
    When the buyer attaches the voucher "transferencia.pdf" of 6000 KB
    Then the buyer is told "El archivo supera los 5 MB. Adjunta una foto o un PDF más liviano."
    And no voucher is uploaded

  Scenario: Incomplete transfer data
    When the buyer attaches the voucher "transferencia.pdf" of 1200 KB
    And the buyer sends the voucher
    Then the field "Monto pagado (PEN)" is marked with "Ingresa el monto, con hasta dos decimales."
    And the field "Código de operación" is marked with "Ingresa el código de operación."
    And the field "Fecha de operación" is marked with "Selecciona la fecha."
    And no voucher is uploaded

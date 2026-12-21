import 'package:dukaan_manager/features/customers/models/customer.dart';
import 'package:dukaan_manager/features/customers/repositories/customer_repository.dart';
import 'package:dukaan_manager/features/customers/screens/customer_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCustomerRepository implements CustomerRepository {
  Customer? createdCustomer;

  @override
  Future<Customer> createCustomer(Customer customer) async {
    createdCustomer = customer.copyWith(id: 'cust_test_1');
    return createdCustomer!;
  }

  @override
  Future<Customer> getCustomerById(String customerId) {
    throw UnimplementedError();
  }

  @override
  Future<List<Customer>> listCustomers({
    String query = '',
    bool activeOnly = true,
  }) async {
    return const [];
  }

  @override
  Future<Customer> updateCustomer(Customer customer) {
    throw UnimplementedError();
  }
}

void main() {
  testWidgets('validates required name, 10-digit mobile, and GSTIN format',
      (tester) async {
    final repo = _FakeCustomerRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerFormScreen(repository: repo),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Enter customer name'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Enter customer name'), findsOneWidget);
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Customer Name *'),
      'Amit Patel',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile Number *'),
      '12345',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'GSTIN (Optional)'),
      'BADGSTIN',
    );

    await tester.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid 15-character GSTIN'), findsOneWidget);
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
    expect(repo.createdCustomer, isNull);
  });

  testWidgets('submits valid customer with Wholesale type and INR amounts',
      (tester) async {
    final repo = _FakeCustomerRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerFormScreen(repository: repo),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Customer Name *'),
      'Neha Desai',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile Number *'),
      '9876500003',
    );
    await tester.tap(find.text('Wholesale'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Credit Limit (Optional)'),
      '3000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Opening Balance (Optional)'),
      '95.50',
    );

    await tester.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.createdCustomer, isNotNull);
    expect(repo.createdCustomer!.name, 'Neha Desai');
    expect(repo.createdCustomer!.mobile, '9876500003');
    expect(repo.createdCustomer!.customerType, CustomerType.wholesale);
    expect(repo.createdCustomer!.creditLimitPaise, 300000);
    expect(repo.createdCustomer!.openingBalancePaise, 9550);
  });
}

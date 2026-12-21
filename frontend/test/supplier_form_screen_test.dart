import 'package:dukaan_manager/features/suppliers/models/supplier.dart';
import 'package:dukaan_manager/features/suppliers/repositories/supplier_repository.dart';
import 'package:dukaan_manager/features/suppliers/screens/supplier_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSupplierRepository implements SupplierRepository {
  Supplier? createdSupplier;

  @override
  Future<Supplier> createSupplier(Supplier supplier) async {
    createdSupplier = supplier.copyWith(id: 'sup_test_1');
    return createdSupplier!;
  }

  @override
  Future<Supplier> getSupplierById(String supplierId) {
    throw UnimplementedError();
  }

  @override
  Future<List<Supplier>> listSuppliers({
    String query = '',
    bool activeOnly = true,
  }) async {
    return const [];
  }

  @override
  Future<Supplier> updateSupplier(Supplier supplier) {
    throw UnimplementedError();
  }
}

void main() {
  testWidgets('validates required supplier name, 10-digit mobile, and GSTIN',
      (tester) async {
    final repo = _FakeSupplierRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: SupplierFormScreen(repository: repo),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter supplier name'), findsOneWidget);
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Supplier Name *'),
      'Shree Traders',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile Number *'),
      '98250',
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
    expect(repo.createdSupplier, isNull);
  });

  testWidgets('submits valid supplier with contact person and opening balance',
      (tester) async {
    final repo = _FakeSupplierRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: SupplierFormScreen(repository: repo),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Supplier Name *'),
      'Metro FMCG',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contact Person (Optional)'),
      'Kiran Joshi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile Number *'),
      '9825000022',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Opening Balance (Optional)'),
      '1250.50',
    );

    await tester.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.createdSupplier, isNotNull);
    expect(repo.createdSupplier!.name, 'Metro FMCG');
    expect(repo.createdSupplier!.contactPerson, 'Kiran Joshi');
    expect(repo.createdSupplier!.mobile, '9825000022');
    expect(repo.createdSupplier!.openingBalancePaise, 125050);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:transaction_tracker/screens/add_transaction_screen.dart';
import 'package:transaction_tracker/services/database_service.dart';
import 'package:transaction_tracker/services/auth_service.dart';
import 'package:transaction_tracker/models/label_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MockDatabaseService extends Mock implements DatabaseService {}
class MockAuthService extends Mock implements AuthService {}
class MockUser extends Mock implements User {}

void main() {
  late MockDatabaseService mockDb;
  late MockAuthService mockAuth;
  late MockUser mockUser;

  setUp(() {
    mockDb = MockDatabaseService();
    mockAuth = MockAuthService();
    mockUser = MockUser();

    when(() => mockAuth.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test-uid');
    when(() => mockUser.displayName).thenReturn('Test User');
  });

  testWidgets('Dropdown should display label names in AddTransactionScreen', (WidgetTester tester) async {
    final labels = [
      LabelModel(id: '1', name: 'Shopping', colorCode: '#FF0000', iconName: 'e59c'),
      LabelModel(id: '2', name: 'Food', colorCode: '#00FF00', iconName: 'e556'),
    ];

    // Mock getLabels stream
    when(() => mockDb.getLabels()).thenAnswer((_) => Stream.value(labels));

    await tester.pumpWidget(MaterialApp(
      home: AddTransactionScreen(
        dbService: mockDb,
        authService: mockAuth,
      ),
    ));

    // Wait for the StreamBuilder to receive the labels
    await tester.pump(Duration.zero);
    await tester.pump();

    // Verify we can find the DropdownButtonFormField
    final dropdownFinder = find.byType(DropdownButtonFormField<LabelModel>);
    expect(dropdownFinder, findsOneWidget);

    // Tap the dropdown to open it
    await tester.tap(dropdownFinder);
    await tester.pumpAndSettle();

    // Check if the label names are visible in the dropdown menu
    expect(find.text('Shopping'), findsWidgets); // findsWidgets because it might be in the selected value too if selected
    expect(find.text('Food'), findsOneWidget);
  });
}

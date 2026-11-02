# Payment System - Quick Start Guide

## 1. Setup Payment Types (First Time)

### Create Your First Payment Type
```dart
// Navigate to Payment Types Screen
context.go('/payments/types');

// Tap "Add Payment Type" button
// Fill the form:
- Name: "Session Payment"
- Default Amount: 100.0
- Description: "Payment for individual session"

// Tap "Save"
```

### Common Payment Types to Create
1. **Session Payment** - Individual session fee
2. **Monthly Subscription** - Monthly recurring fee
3. **Notebook** - Study materials cost
4. **Revision** - Extra revision session
5. **Exam Fee** - Examination cost
6. **Course Fee** - Complete course payment
7. **Other** - Miscellaneous payments

## 2. Create a Payment

### Quick Steps
```dart
// 1. Navigate to Payments Screen
context.go('/payments');

// 2. Tap "Add Payment" FAB button

// 3. Fill the form:
- Student: Select from dropdown
- Payment Type: Select from dropdown
- Amount: Enter amount (or use default from type)
- Discount: Enter discount if applicable
- Due Date: Select date
- Session: (Optional) Link to session
- Group: (Optional) Link to group
- Notes: Add any notes

// 4. Tap "Save"
```

### Example: Create Session Payment
```dart
final payment = PaymentModel(
  title: "July Session Payment",
  amount: 100.0,
  discount: 10.0, // 10% discount
  finalAmount: 90.0, // Auto-calculated
  status: PaymentStatus.pending,
  dueDate: DateTime.now().add(Duration(days: 7)),
  studentId: "student_123",
  studentName: "Ahmed Hassan",
  paymentTypeId: "pt_session",
  paymentTypeName: "Session Payment",
);

await context.read<PaymentsCubit>().createPayment(payment);
```

## 3. Mark Payment as Paid

### Method 1: From Payments List
```dart
// 1. Go to Payments List
context.go('/payments');

// 2. Find the payment
// 3. Tap on payment card
// 4. Tap "Mark as Paid" button
// 5. Confirm
```

### Method 2: Programmatically
```dart
await context.read<PaymentsCubit>().markPaymentAsPaid(
  paymentId: 'pay_123',
  paymentDate: DateTime.now(),
);
```

## 4. View Student Ledger

### Navigate to Ledger
```dart
// From Students List
context.go('/payments/ledger/student_123');

// Or from Payment Details
// Tap "View Ledger" button
```

### What You'll See
- **Total Paid**: Sum of all paid payments
- **Total Pending**: Sum of pending payments
- **Outstanding Balance**: Pending amount
- **Payment History**: Complete timeline
- **Overdue Payments**: Highlighted in red

## 5. View Dashboard Statistics

### Navigate to Dashboard
```dart
context.go('/payments/dashboard');
```

### Statistics Displayed
1. **Collected Today**: Payments received today
2. **Collected This Month**: Monthly revenue
3. **Outstanding Balance**: Total pending
4. **Pending Count**: Number of pending payments
5. **Recent Payments**: Last 10 payments

## 6. Filter Payments

### Filter by Status
```dart
// Use filter bar at top of Payments List
// Tap status button:
- All (default)
- Paid (green)
- Pending (orange)
- Cancelled (red)
```

### Filter by Student
```dart
// Use student dropdown
// Select student from list
// Payments filtered automatically
```

### Filter by Date Range
```dart
// Use date range picker
// Select from date and to date
// View payments in range
```

## 7. Search Payments

### Real-Time Search
```dart
// In Payments List screen
// Type in search bar
// Search by:
- Student name
- Payment title
- Notes
```

## 8. Common Workflows

### Workflow 1: Monthly Subscription Setup
```dart
// 1. Create Payment Type
final monthlyType = PaymentTypeModel(
  name: "Monthly Subscription",
  defaultAmount: 400.0,
  description: "Monthly recurring payment",
);

// 2. Create payment for each student
for (var student in students) {
  final payment = PaymentModel(
    title: "July 2026 Subscription",
    amount: 400.0,
    status: PaymentStatus.pending,
    dueDate: DateTime(2026, 7, 31),
    studentId: student.id,
    paymentTypeId: monthlyType.id,
  );
  await createPayment(payment);
}

// 3. Mark as paid when received
// 4. Repeat monthly
```

### Workflow 2: Session-Based Payment
```dart
// 1. After session ends
context.go('/attendance/session/session_123');

// 2. Tap "Create Payment" from session details

// 3. Payment auto-filled with:
- Student from session
- Group from session
- Session linked
- Default "Session Payment" type

// 4. Adjust amount if needed
// 5. Save
```

### Workflow 3: Bulk Payment Collection
```dart
// 1. Go to Payments List
context.go('/payments');

// 2. Filter by Status: Pending
// 3. Filter by Due Date: Today or Before
// 4. See all overdue/due payments
// 5. Mark each as paid when collected
```

### Workflow 4: Student Financial Review
```dart
// Before parent meeting:
// 1. Open Student Ledger
context.go('/payments/ledger/student_123');

// 2. Review:
- Total amount paid
- Outstanding balance
- Payment history
- Overdue payments

// 3. Discuss with parents
// 4. Create new payment if needed
```

## 9. Using with BLoC Pattern

### Listen to States
```dart
BlocListener<PaymentsCubit, PaymentsState>(
  listener: (context, state) {
    if (state is PaymentCreated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment created successfully')),
      );
    } else if (state is PaymentCreateError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${state.message}')),
      );
    }
  },
  child: YourWidget(),
);
```

### Load Data
```dart
@override
void initState() {
  super.initState();
  // Load payments
  context.read<PaymentsCubit>().loadPayments();
  
  // Load payment types
  context.read<PaymentsCubit>().loadPaymentTypes();
  
  // Load dashboard stats
  context.read<PaymentsCubit>().loadDashboardStats();
}
```

### Display Data
```dart
BlocBuilder<PaymentsCubit, PaymentsState>(
  builder: (context, state) {
    if (state is PaymentsLoading) {
      return Center(child: CircularProgressIndicator());
    } else if (state is PaymentsLoaded) {
      return ListView.builder(
        itemCount: state.payments.length,
        itemBuilder: (context, index) {
          return PaymentCard(payment: state.payments[index]);
        },
      );
    } else if (state is PaymentsError) {
      return Center(child: Text('Error: ${state.message}'));
    }
    return SizedBox();
  },
);
```

## 10. Firestore Queries (Backend)

### Get All Payments for Teacher
```javascript
// Cloud Function or Client
const payments = await db.collection('payments')
  .where('teacherId', '==', teacherId)
  .orderBy('createdAt', 'desc')
  .limit(20)
  .get();
```

### Get Pending Payments
```javascript
const pending = await db.collection('payments')
  .where('teacherId', '==', teacherId)
  .where('status', '==', 'pending')
  .orderBy('dueDate', 'asc')
  .get();
```

### Get Student Ledger
```javascript
const ledger = await db.collection('payments')
  .where('teacherId', '==', teacherId)
  .where('studentId', '==', studentId)
  .orderBy('createdAt', 'desc')
  .get();

// Calculate totals
const totalPaid = ledger.docs
  .filter(doc => doc.data().status === 'paid')
  .reduce((sum, doc) => sum + doc.data().finalAmount, 0);

const totalPending = ledger.docs
  .filter(doc => doc.data().status === 'pending')
  .reduce((sum, doc) => sum + doc.data().finalAmount, 0);
```

### Get Dashboard Statistics
```javascript
// Collected Today
const today = new Date();
today.setHours(0, 0, 0, 0);

const collectedToday = await db.collection('payments')
  .where('teacherId', '==', teacherId)
  .where('status', '==', 'paid')
  .where('paymentDate', '>=', today)
  .get();

const totalToday = collectedToday.docs
  .reduce((sum, doc) => sum + doc.data().finalAmount, 0);

// Collected This Month
const monthStart = new Date(today.getFullYear(), today.getMonth(), 1);

const collectedMonth = await db.collection('payments')
  .where('teacherId', '==', teacherId)
  .where('status', '==', 'paid')
  .where('paymentDate', '>=', monthStart)
  .get();

const totalMonth = collectedMonth.docs
  .reduce((sum, doc) => sum + doc.data().finalAmount, 0);
```

## 11. Common Issues & Solutions

### Issue: Payment not showing in list
**Solution**: Check filters - reset all filters and search

### Issue: Final amount not calculating
**Solution**: Ensure discount is a number, not string

### Issue: Cannot mark as paid
**Solution**: Check payment status - only pending can be marked as paid

### Issue: Student ledger empty
**Solution**: Ensure payments have correct studentId

### Issue: Dashboard showing zero
**Solution**: Check date range - payments may be outside current period

## 12. Best Practices

### ✅ DO
- Create payment types before creating payments
- Always set due dates for pending payments
- Add notes for clarity
- Review student ledger regularly
- Mark payments as paid immediately when received
- Use filters to focus on specific payments
- Check overdue payments daily

### ❌ DON'T
- Don't delete paid payments (use cancel instead)
- Don't change payment amount after marking as paid
- Don't skip linking to students
- Don't forget to set due dates
- Don't create duplicate payment types

## 13. Keyboard Shortcuts (Future)

```
Ctrl + N: New Payment
Ctrl + F: Search Payments
Ctrl + P: Mark as Paid
Ctrl + D: View Dashboard
Ctrl + L: View Ledger
```

## 14. Mobile Gestures

```
Swipe Right: Mark as Paid
Swipe Left: Cancel Payment
Long Press: View Details
Pull Down: Refresh List
```

## Support

For issues or questions, refer to:
- `PAYMENTS_MODULE_COMPLETE.md` - Complete documentation
- `PAYMENTS_IMPLEMENTATION_SUMMARY.md` - Implementation details

---

**Last Updated**: July 18, 2026

# 📊 Reports Module - Quick Start Guide

## 🚀 Getting Started

### Prerequisites
All dependencies are already added to `pubspec.yaml`:
```yaml
fl_chart: ^0.69.0        # Charts
pdf: ^3.11.1             # PDF generation
printing: ^5.13.2        # PDF sharing
excel: ^4.0.6            # Excel generation
share_plus: ^10.1.2      # Share functionality
```

Run: `flutter pub get` ✅ (Already done)

## 📱 Usage in Your App

### 1. Navigate to Reports Dashboard

From Teacher Dashboard:
```dart
ElevatedButton(
  onPressed: () {
    context.pushNamed('reportsDashboard', extra: {
      'teacherId': teacherId,
      'teacherName': teacherName,
    });
  },
  child: const Text('View Reports'),
)
```

### 2. Generate Specific Report

Navigate directly to a report:
```dart
// Attendance Report
context.pushNamed('attendanceReport', extra: {
  'teacherId': teacherId,
  'teacherName': teacherName,
});

// Payment Report
context.pushNamed('paymentReport', extra: {
  'teacherId': teacherId,
  'teacherName': teacherName,
});

// Homework Report
context.pushNamed('homeworkReport', extra: {
  'teacherId': teacherId,
  'teacherName': teacherName,
});
```

### 3. View Reports History

```dart
context.pushNamed('reportsHistory', extra: teacherId);
```

## 🎯 Available Reports

### 1. Attendance Report 📅
**Route**: `attendanceReport`

**Features**:
- Total sessions, students, present/absent counts
- Attendance rate percentage
- Pie chart (Present vs Absent)
- Daily attendance line chart
- Student-wise attendance breakdown
- Session details table

**Export**: PDF & Excel

---

### 2. Payment Report 💰
**Route**: `paymentReport`

**Features**:
- Total amount, paid, pending, cancelled
- Financial summary cards
- Payment status pie chart
- Student payment breakdown
- Recent payments list

**Export**: PDF & Excel

---

### 3. Homework Report 📚
**Route**: `homeworkReport`

**Features**:
- Total homework, submissions, completed, pending
- Completion rate percentage
- Pie chart (Completed vs Pending)
- Student performance bar chart (top 10)
- Homework details with deadlines

**Export**: PDF & Excel

---

### 4. Students Report 👨‍🎓
**Route**: `studentsReport`

**Status**: Coming Soon (UI ready)

---

### 5. Groups Report 👥
**Route**: `groupsReport`

**Status**: Coming Soon (UI ready)

## 📊 Period Selection

All reports support:
- **Weekly**: Last 7 days
- **Monthly**: Current month
- **Yearly**: Current year
- **Custom**: Pick start and end dates

## 📤 Exporting Reports

### PDF Export
1. Generate report
2. Tap download icon in app bar
3. Select "Export PDF"
4. PDF opens in share dialog
5. Save or share via email, WhatsApp, etc.

### Excel Export
1. Generate report
2. Tap download icon in app bar
3. Select "Export Excel"
4. Excel file opens in share dialog
5. Save or share

## 🎨 UI Components

### Summary Cards
Each report has summary cards showing:
- Key metrics with icons
- Color-coded values
- Clear labels

### Charts
- **Pie Charts**: Distribution visualization
- **Line Charts**: Trends over time
- **Bar Charts**: Comparisons

### Data Tables
- Sortable columns
- Formatted values
- Color-coded status

## 🔧 Customization

### Change Report Colors
Edit `lib/config/theme/app_colors.dart`:
```dart
class AppColors {
  static const primary = Color(0xFF6366F1);  // Main color
  // ... other colors
}
```

### Modify PDF Styling
Edit `lib/features/reports/data/services/pdf_service.dart`:
```dart
// Change header style
pw.Text(
  title,
  style: pw.TextStyle(
    fontSize: 24,  // Adjust size
    fontWeight: pw.FontWeight.bold,
  ),
)
```

### Modify Excel Styling
Edit `lib/features/reports/data/services/excel_service.dart`:
```dart
// Customize cell styles
sheet.cell(CellIndex.indexByString('A1'))
  ..value = 'Header'
  ..cellStyle = CellStyle(
    bold: true,
    fontSize: 14,
  );
```

## 🐛 Troubleshooting

### Issue: Reports not showing data
**Solution**: Check Firebase Firestore rules and ensure teacher has access to data.

### Issue: PDF export not working
**Solution**: Check permissions for file writing on Android (Storage permission).

### Issue: Charts not displaying
**Solution**: Ensure `fl_chart` dependency is properly installed: `flutter pub get`

### Issue: Date range not working
**Solution**: Verify Firestore timestamps are properly formatted in your data.

## 📦 Data Requirements

### Firestore Collections Required

#### For Attendance Report:
```
attendance_sessions/
  - teacherId
  - date
  - studentRecords[]
```

#### For Payment Report:
```
payments/
  - teacherId
  - studentId
  - amount
  - status
  - date
```

#### For Homework Report:
```
homework/
  - teacherId
  - title
  - deadline
  - submissions[]
```

## 🎯 Best Practices

1. **Generate reports regularly**: Weekly reviews help track progress
2. **Export for records**: Save PDFs for documentation
3. **Share with stakeholders**: Email reports to parents/admins
4. **Review trends**: Use line charts to spot patterns
5. **Filter by period**: Use custom dates for specific analysis

## 📞 Support

For issues or questions:
1. Check `REPORTS_MODULE_COMPLETE.md` for full documentation
2. Review code comments in report screens
3. Examine Cubit state management logic

## 🎉 You're Ready!

The Reports Module is fully integrated and ready to use. Start generating insightful reports for your educational platform! 📊✨

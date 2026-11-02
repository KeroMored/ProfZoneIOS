# Groups Module - Quick Start Guide 🚀

## 📱 For Teachers

### How to Access Groups
1. Open app
2. Navigate to Groups section
3. View all your groups organized by grade

---

## ✨ What You Can Do

### Create a Group
1. Tap the **"Create Group"** FAB button
2. Enter:
   - Group Name (e.g., "Group A")
   - Grade (e.g., "Grade 1")
   - Description (optional)
3. Tap **"Create"**
4. ✅ Done! Group created

### Edit a Group
1. Find the group card
2. Tap **⋮** (more menu)
3. Select **"Edit"**
4. Update fields
5. Tap **"Update"**
6. ✅ Done! Group updated

### Archive a Group
1. Find the group card
2. Tap **⋮** (more menu)
3. Select **"Archive"**
4. ✅ Done! Group archived

### Delete a Group
1. Find the group card
2. Tap **⋮** (more menu)
3. Select **"Delete"**
4. Confirm deletion
5. ✅ Done! Group deleted
   
**Note:** Cannot delete groups with students. Move students first.

### Filter Groups
- **By Grade:** Use grade dropdown
- **By Status:** Use status dropdown (All/Active/Archived)

### View Group Details
1. Tap on any group card
2. See:
   - Group information
   - Statistics (students, attendance, homework, revenue)
   - Quick actions
   - Sections (students, attendance, homework, payments)

---

## 🎨 UI Overview

### Groups List Screen
```
┌─────────────────────────────────┐
│ Groups                    🔄    │ ← App Bar
├─────────────────────────────────┤
│ [All Grades ▼] [Active ▼]      │ ← Filters
├─────────────────────────────────┤
│ ┌───────────────────────────┐   │
│ │ Grade 1        Archived    │   │
│ │                      ⋮     │   │
│ │ Group A                    │   │ ← Group Card
│ │ Morning class              │   │
│ │                            │   │
│ │ 👥 25  ✓ 85%  📝 70%  💰   │   │
│ │ Students  Attend  HW   Rev │   │
│ │                            │   │
│ │ 🕐 Created 2 weeks ago     │   │
│ └───────────────────────────┘   │
│                                 │
│ ┌───────────────────────────┐   │
│ │ Grade 2                    │   │
│ │                      ⋮     │   │
│ │ Group B                    │   │
│ └───────────────────────────┘   │
├─────────────────────────────────┤
│              [+ Create Group]   │ ← FAB
└─────────────────────────────────┘
```

### Group Detail Screen
```
┌─────────────────────────────────┐
│ ←    Group A                    │ ← Collapsible Header
│                                 │
│     🔷 Group Icon               │
├─────────────────────────────────┤
│ ┌───────────────────────────┐   │
│ │ Grade 1        Archived   │   │ ← Info Card
│ │ Morning class             │   │
│ └───────────────────────────┘   │
│                                 │
│ Statistics                      │
│ ┌───────────────────────────┐   │
│ │ 👥 25    |    ✓ 85%       │   │ ← Stats Card
│ │ Students |   Attendance    │   │
│ │─────────────────────────│   │
│ │ 📝 70%   |    💰 5,000   │   │
│ │ Homework |    Revenue     │   │
│ │                           │   │
│ │ ⚠️ Pending: 1,200 EGP    │   │
│ └───────────────────────────┘   │
│                                 │
│ Quick Actions                   │
│ ┌────────┐  ┌─────────────┐    │
│ │➕ Add  │  │👥 Move      │    │
│ │Student │  │Students     │    │
│ └────────┘  └─────────────┘    │
│                                 │
│ View Details                    │
│ ┌───────────────────────────┐   │
│ │ 👥 Students - 25 students │→ │
│ │ ✓ Attendance - 85% rate   │→ │
│ │ 📝 Homework - 10 assign.  │→ │
│ │ 💰 Payments - 5,000 EGP   │→ │
│ └───────────────────────────┘   │
└─────────────────────────────────┘
```

---

## 🎯 Use Cases

### Scenario 1: New Academic Year
**Goal:** Set up groups for new year

1. Create groups for each grade:
   - Grade 1 → Group A, Group B
   - Grade 2 → Group A, Group B
   - Grade 3 → Group A
2. Assign students to groups (upcoming feature)
3. Start tracking attendance, homework, payments

### Scenario 2: Reorganize Students
**Goal:** Move students between groups

1. Open group details
2. Tap "Move Students"
3. Select students
4. Choose destination group
5. Confirm move

### Scenario 3: Archive Old Groups
**Goal:** Clean up completed groups

1. Filter by status → Active
2. Find completed groups
3. Archive each one
4. They're hidden from default view but still accessible

### Scenario 4: Track Group Performance
**Goal:** Monitor group statistics

1. Open group details
2. View statistics card:
   - Student count
   - Attendance rate
   - Homework completion
   - Revenue & pending payments
3. Compare with other groups
4. Take action as needed

---

## 💡 Pro Tips

### Organization
- **Use clear names**: "Group A Morning", "Group B Evening"
- **Add descriptions**: Include schedule or special notes
- **Archive old groups**: Keep active list clean

### Filtering
- **Filter by grade** to focus on one level
- **Filter by status** to see archived groups
- **Use "All"** to see everything

### Performance Tracking
- Check statistics regularly
- Compare attendance rates between groups
- Monitor homework completion trends
- Track revenue and pending payments

### Best Practices
1. Create groups at start of term
2. Use consistent naming (Group A, B, C)
3. Add meaningful descriptions
4. Archive groups at end of term
5. Review statistics weekly

---

## 🔧 Code Integration

### Navigate to Groups
```dart
// From anywhere in the app
context.push('/groups', extra: teacherId);
```

### Add to Teacher Dashboard
```dart
// In teacher_dashboard_screen.dart
ListTile(
  leading: Icon(Icons.group_work),
  title: Text('Groups'),
  subtitle: Text('Manage your groups'),
  trailing: Icon(Icons.arrow_forward_ios),
  onTap: () => context.push('/groups', extra: teacherId),
)
```

### Show Group in Student Card
```dart
// In students list
Text('Group: ${student.groupName ?? "Not assigned"}')
```

---

## 📊 Statistics Explained

### Student Count
- Total students currently in group
- Updates automatically when students added/removed

### Attendance Rate
- Percentage of students present in sessions
- Formula: (Present / Total Sessions) × 100
- Higher is better

### Homework Completion
- Percentage of homework completed
- Formula: (Completed / Total) × 100
- Tracks group performance

### Revenue
- Total payments received from group
- In EGP (Egyptian Pounds)
- Helps track income per group

### Pending Payments
- Outstanding payments from students
- Warning shown if > 0
- Red alert for follow-up

---

## 🎨 Color Coding

| Color | Meaning |
|-------|---------|
| 🔵 Blue | Student-related stats |
| 🟢 Green | Attendance-related |
| 🟠 Orange | Homework-related |
| 🟣 Purple | Payment-related |
| 🔴 Red | Warnings/Pending |
| ⚫ Gray | Archived status |

---

## ⚠️ Common Issues

### "Cannot delete group with students"
**Solution:** Move or remove all students first, then delete

### Statistics not updating
**Solution:** Refresh the screen (pull down or tap refresh icon)

### Group not showing in filter
**Solution:** Check if it's archived (change status filter)

### Missing grade in dropdown
**Solution:** Create a group with that grade first

---

## 🚀 What's Next

### Coming Soon
- ✅ Assign students to groups
- ✅ Bulk student operations
- ✅ Group schedule management
- ✅ Attendance by group
- ✅ Homework by group
- ✅ Payment tracking by group
- ✅ Export group reports
- ✅ Group analytics

---

## 📞 Need Help?

### Documentation
- Full Docs: `GROUPS_MODULE_COMPLETE.md`
- Architecture: `ARCHITECTURE.md`
- API Contracts: `API_CONTRACTS.md`

### Quick Actions
```dart
// Create group
context.read<GroupsCubit>().createGroup(
  teacherId: teacherId,
  name: 'Group A',
  grade: 'Grade 1',
);

// Update group
context.read<GroupsCubit>().updateGroup(
  groupId,
  {'name': 'New Name'},
);

// Delete group
context.read<GroupsCubit>().deleteGroup(groupId);

// Archive group
context.read<GroupsCubit>().archiveGroup(groupId);

// Filter by grade
context.read<GroupsCubit>().filterByGrade('Grade 1');
```

---

## ✅ Feature Checklist

- ✅ Create groups
- ✅ Edit groups
- ✅ Delete groups
- ✅ Archive groups
- ✅ Filter by grade
- ✅ Filter by status
- ✅ View statistics
- ✅ Pagination
- ✅ Pull to refresh
- ✅ Beautiful Material 3 UI
- ✅ Error handling
- ✅ Loading states
- ✅ Empty states

---

**Status:** Production Ready ✅  
**Last Updated:** July 18, 2026  
**Version:** 1.0.0

🎉 **Happy Group Management!** 🎉

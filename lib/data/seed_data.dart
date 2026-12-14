import '../core/utils/calendar_system.dart';
import 'app_data.dart';
import 'models/academic.dart';
import 'models/exam_event.dart';
import 'models/settings.dart';
import 'models/work.dart';
import 'semester_title.dart';

/// Sample ("mock") data modelled on the Figcraft design: Hossein Ahmadi,
/// computer engineering, six courses / 18 units, one extended assignment,
/// an OS midterm in five days ... All dates are relative to [now] so the demo
/// always looks alive.
AppData buildSeedData(DateTime now, {AppSettings? settings}) {
  var next = 1;
  int id() => next++;
  int ms(DateTime d) => d.millisecondsSinceEpoch;
  DateTime day(int offset, [int h = 23, int m = 59]) {
    final d = addDays(dateOnly(now), offset);
    return DateTime(d.year, d.month, d.day, h, m);
  }

  final created = ms(now);
  final semId = id();
  final sem = Semester(
    id: semId,
    title: defaultSemesterTitle(now, 'fa'),
    startDate: ms(addDays(dateOnly(now), -45)),
    endDate: ms(addDays(dateOnly(now), 75)),
    createdAt: created,
  );
  final past2 = Semester(
    id: id(),
    title: 'نیم‌سال دوم ۱۴۰۴-۱۴۰۵',
    startDate: ms(addDays(dateOnly(now), -300)),
    endDate: ms(addDays(dateOnly(now), -190)),
    isArchived: true,
    gpa: 18.20,
    totalCredits: 20,
    createdAt: created,
  );
  final past1 = Semester(
    id: id(),
    title: 'نیم‌سال اول ۱۴۰۴-۱۴۰۵',
    startDate: ms(addDays(dateOnly(now), -480)),
    endDate: ms(addDays(dateOnly(now), -370)),
    isArchived: true,
    gpa: 17.90,
    totalCredits: 17,
    createdAt: created,
  );

  final courses = <Course>[];
  Course course(
      String title, String code, String prof, String color, String room) {
    final c = Course(
      id: id(),
      semesterId: semId,
      title: title,
      code: code,
      instructor: prof,
      credits: 3,
      colorHex: color,
      defaultRoom: room,
      createdAt: created,
    );
    courses.add(c);
    return c;
  }

  final ds = course('ساختمان داده‌ها و الگوریتم‌ها', 'CE204',
      'دکتر علیرضا محمدی', '#2563EB', '۱۰۲ مهندسی');
  final os = course(
      'سیستم‌های عامل', 'CE312', 'دکتر حمید حسینی', '#0D9488', '۲۰۴ مهندسی');
  final db = course(
      'پایگاه داده‌ها', 'CE326', 'دکتر زهرا کریمی', '#7C3AED', '۲۱۰ مهندسی');
  final net = course('شبکه‌های کامپیوتری', 'CE342', 'مهندس رضا اکبری',
      '#D97706', '۳۰۱ مهندسی');
  final se = course('مهندسی نرم‌افزار', 'CE355', 'دکتر نیلوفر رضایی', '#DC2626',
      '۱۱۰ مهندسی');
  final dm = course(
      'ریاضیات گسسته', 'MA208', 'دکتر سعید نوری', '#0EA5E9', '۱۰۱ ریاضی');

  final sessions = <TimetableSession>[];
  void session(Course c, int dow, String s, String e,
      {String? room, String? topic}) {
    sessions.add(TimetableSession(
      id: id(),
      courseId: c.id,
      dayOfWeek: dow,
      startTime: s,
      endTime: e,
      classroom: room ?? c.defaultRoom ?? '',
      topic: topic,
    ));
  }

  // 1 = Saturday ... 7 = Friday
  session(ds, 1, '08:00', '10:00', topic: 'پیمایش و درج در درخت BST');
  session(ds, 3, '08:00', '10:00', topic: 'درخت متعادل AVL');
  session(os, 3, '13:30', '15:30', topic: 'زمان‌بندی CPU');
  session(os, 5, '13:30', '15:30', topic: 'بن‌بست');
  session(db, 2, '10:00', '12:00', topic: 'نرمال‌سازی');
  session(db, 4, '10:00', '12:00');
  session(net, 4, '14:00', '16:00', topic: 'لایه شبکه');
  session(se, 5, '10:00', '12:00');
  session(dm, 1, '10:30', '12:00');
  session(dm, 6, '08:00', '10:00');

  final assignments = <Assignment>[];
  final checklist = <ChecklistItem>[];
  final extensions = <DeadlineExtension>[];

  Assignment assignment(Course c, String title, DateTime due, List<bool> items,
      {DateTime? extended, String? reason, bool done = false, String? desc}) {
    final a = Assignment(
      id: id(),
      courseId: c.id,
      title: title,
      description: desc,
      originalDeadline: ms(due),
      extendedDeadline: extended == null ? null : ms(extended),
      extensionReason: reason,
      isCompleted: done,
      createdAt: ms(addDays(due, -14)),
    );
    assignments.add(a);
    final titles = ['سوال', 'سوال', 'سوال', 'سوال'];
    for (var i = 0; i < items.length; i++) {
      checklist.add(ChecklistItem(
        id: id(),
        assignmentId: a.id,
        title: '${titles[i % 4]} ${i + 1}',
        isDone: items[i] || done,
        sortOrder: i,
      ));
    }
    if (extended != null) {
      extensions.add(DeadlineExtension(
        id: id(),
        assignmentId: a.id,
        previousDeadline: ms(due),
        newDeadline: ms(extended),
        reason: reason,
        createdAt: ms(addDays(due, -2)),
      ));
    }
    return a;
  }

  final avl = assignment(
    ds,
    'تمرین ۳: درخت جستجو و AVL',
    day(3),
    [true, true, false],
    extended: day(6),
    reason: 'هماهنگی با استاد جهت تکمیل پیاده‌سازی',
    desc: 'پیاده‌سازی درخت جستجوی دودویی و چرخش‌های AVL',
  );
  // Rename the generated checklist items to the ones of the design.
  final names = [
    'سوال ۱: درج و حذف در BST',
    'سوال ۲: پیمایش درخت',
    'سوال ۳: چرخش‌های AVL'
  ];
  for (var i = 0; i < checklist.length; i++) {
    if (checklist[i].assignmentId == avl.id) {
      checklist[i] =
          checklist[i].copyWith(title: names[checklist[i].sortOrder]);
    }
  }
  assignment(ds, 'تمرین ۲: لیست پیوندی', day(-10), [true, true], done: true);
  assignment(
      os, 'تمرین ۲: زمان‌بندی پردازه‌ها', day(2), [true, false, false, false]);
  assignment(db, 'تمرین ۴: نرمال‌سازی', day(9), [false, false, false]);
  assignment(net, 'تمرین ۱: مسیریابی', day(-2), [true, false, false]);
  assignment(se, 'تمرین ۱: مستند نیازمندی‌ها', day(7), [false, false]);

  final projects = <Project>[];
  final phases = <ProjectPhase>[];
  final tasks = <ProjectTask>[];
  void project(Course c, String title, String desc,
      List<(String, int, bool, List<(String, bool)>)> ph) {
    final p = Project(
        id: id(),
        courseId: c.id,
        title: title,
        description: desc,
        createdAt: created);
    projects.add(p);
    for (var i = 0; i < ph.length; i++) {
      final item = ph[i];
      final phase = ProjectPhase(
        id: id(),
        projectId: p.id,
        phaseNumber: i + 1,
        title: item.$1,
        description: null,
        deadline: ms(day(item.$2)),
        isCompleted: item.$3,
      );
      phases.add(phase);
      for (final t in item.$4) {
        tasks.add(ProjectTask(
            id: id(), phaseId: phase.id, title: t.$1, isCompleted: t.$2));
      }
    }
  }

  project(ds, 'پیاده‌سازی کتابخانه درخت‌ها',
      'پروژه چندمرحله‌ای درس ساختمان داده‌ها', [
    (
      'فاز ۱: ساختار جستجو',
      11,
      false,
      [
        ('طراحی کلاس گره', true),
        ('پیاده‌سازی درج', false),
        ('نوشتن تست', false)
      ]
    ),
    ('فاز ۲: درخت AVL', 25, false, [('چرخش‌ها', false), ('بهینه‌سازی', false)]),
    ('فاز ۳: گزارش نهایی', 39, false, [('نوشتن گزارش', false)]),
  ]);
  project(os, 'طراحی و پیاده‌سازی سیستم فایل', 'پروژه گروهی', [
    (
      'فاز ۱: ساختار inode',
      11,
      false,
      [('طراحی ساختار', true), ('پیاده‌سازی', false)]
    ),
    ('فاز ۲: دایرکتوری‌ها', 26, false, [('پیاده‌سازی', false)]),
    ('فاز ۳: تست و ارائه', 40, false, [('ارائه', false)]),
  ]);
  project(db, 'پروژه پایگاه داده', 'طراحی پایگاه داده دانشگاه', [
    ('فاز ۱: مدل ER', -5, true, [('نمودار ER', true), ('مستندات', true)]),
    (
      'فاز ۲: پیاده‌سازی SQL',
      8,
      false,
      [
        ('ایجاد جدول‌ها', true),
        ('نوشتن کوئری‌ها', false),
        ('بهینه‌سازی', false)
      ]
    ),
  ]);

  final exams = <Exam>[
    Exam(
      id: id(),
      courseId: os.id,
      title: 'میان‌ترم سیستم‌های عامل',
      examType: ExamType.midterm,
      examDate: ms(day(5, 10, 0)),
      classroom: 'تالار امتحانات شماره ۲',
      seatNumber: '۱۲',
      topics: 'مدیریت فرآیندها، الگوریتم‌های زمان‌بندی پردازنده و همگام‌سازی',
      prepPercent: 40,
    ),
    Exam(
      id: id(),
      courseId: ds.id,
      title: 'کوییز درخت‌ها',
      examType: ExamType.quiz,
      examDate: ms(day(2, 8, 0)),
      classroom: '۱۰۲ مهندسی',
      topics: 'BST، پیمایش، AVL',
      prepPercent: 60,
    ),
    Exam(
      id: id(),
      courseId: db.id,
      title: 'پایان‌ترم پایگاه داده‌ها',
      examType: ExamType.finalExam,
      examDate: ms(day(48, 9, 0)),
      classroom: 'تالار ۱',
      prepPercent: 0,
    ),
  ];

  final events = <AppEvent>[
    AppEvent(
      id: id(),
      title: 'کارگاه آموزشی فلاتر',
      description: 'کارگاه یک‌روزه توسعه اپلیکیشن موبایل',
      category: EventCategory.workshop,
      eventDate: ms(day(3, 16, 0)),
      location: 'سالن همایش دانشکده',
      hasReminder: true,
      organizer: 'انجمن علمی کامپیوتر',
    ),
    AppEvent(
      id: id(),
      title: 'قرار مطالعه گروهی',
      category: EventCategory.personal,
      eventDate: ms(day(1, 18, 0)),
      location: 'کتابخانه مرکزی',
    ),
    AppEvent(
      id: id(),
      title: 'سمینار هوش مصنوعی',
      category: EventCategory.seminar,
      eventDate: ms(day(8, 14, 0)),
      location: 'سالن ۳',
      organizer: 'دانشکده مهندسی کامپیوتر',
    ),
    AppEvent(
      id: id(),
      title: 'مسابقه فوتسال دانشکده‌ها',
      category: EventCategory.sports,
      eventDate: ms(day(6, 17, 0)),
      location: 'سالن ورزشی',
    ),
  ];

  final logs = <ActivityLog>[
    ActivityLog(
      id: id(),
      kind: 'backup',
      title: 'backup_ok',
      createdAt: ms(addDays(now, -1)),
    ),
  ];

  return AppData(
    semesters: [past1, past2, sem],
    courses: courses,
    sessions: sessions,
    assignments: assignments,
    checklist: checklist,
    extensions: extensions,
    projects: projects,
    phases: phases,
    tasks: tasks,
    exams: exams,
    events: events,
    activity: logs,
    profile: const UserProfile(
      name: 'حسین احمدی',
      major: 'مهندسی کامپیوتر',
      faculty: 'دانشکده مهندسی کامپیوتر',
      studentId: '۹۹۱۰۲۳۴۵',
      entryYear: '۱۳۹۹',
      gpa: 18.45,
    ),
    settings: (settings ?? const AppSettings()).copyWith(onboardingDone: true),
    nextId: next,
  );
}

/// A brand new, empty data set with a single active semester.
AppData buildEmptyData(DateTime now, String lang, {AppSettings? settings}) {
  final (start, end) = defaultSemesterRange(now);
  return AppData(
    semesters: [
      Semester(
        id: 1,
        title: defaultSemesterTitle(now, lang),
        startDate: start.millisecondsSinceEpoch,
        endDate: end.millisecondsSinceEpoch,
        createdAt: now.millisecondsSinceEpoch,
      ),
    ],
    settings: (settings ?? AppSettings(languageCode: lang)),
    nextId: 2,
  );
}

import 'package:benchbell_app/core/job_code.dart';
import 'package:benchbell_app/core/job_status.dart';
import 'package:benchbell_app/core/time_format.dart';
import 'package:benchbell_app/features/shop/data/job.dart';
import 'package:benchbell_app/features/shop/job_draft.dart';
import 'package:benchbell_app/features/shop/step_message.dart';
import 'package:flutter_test/flutter_test.dart';

Job job({JobStatus status = JobStatus.ready, int followers = 1}) => Job(
  id: 'job-00000001',
  code: 'R7Q4K2',
  customerName: 'Maria',
  item: 'iPhone 13',
  problem: 'Broken screen',
  status: status,
  createdAt: DateTime.utc(2026, 12, 2, 10),
  followersCount: followers,
);

void main() {
  group('job code (spec §2 rule 3)', () {
    test('typing ignores case and spaces; letters a code never has are dropped; at most 6', () {
      expect(JobCode.normalize('r7q 4k2'), 'R7Q4K2');
      expect(JobCode.normalize(' R7Q-4K2 '), 'R7Q4K2');
      expect(JobCode.normalize('O0I1L'), '');
      expect(JobCode.normalize('ABCDEFGH'), 'ABCDEF');
      expect(JobCode.isComplete('R7Q4K2'), isTrue);
      expect(JobCode.isComplete('R7Q4K'), isFalse);
      expect(JobCode.isComplete('R7Q4K0'), isFalse);
    });

    test('shown as "R7Q 4K2"', () {
      expect(JobCode.format('R7Q4K2'), 'R7Q 4K2');
    });

    test('the QR holds benchbell:CODE; anything else is not a Benchbell ticket', () {
      expect(JobCode.qrPayload('R7Q4K2'), 'benchbell:R7Q4K2');
      expect(JobCode.fromQr('benchbell:R7Q4K2'), 'R7Q4K2');
      expect(JobCode.fromQr('  BENCHBELL:r7q4k2 '), 'R7Q4K2');
      for (final bad in [
        null,
        '',
        'R7Q4K2',
        'https://example.com',
        'benchbell:',
        'benchbell:R7Q4K',
        'benchbell:R7Q4K0',
      ]) {
        expect(JobCode.fromQr(bad), isNull, reason: '$bad');
      }
    });
  });

  group('job status (spec §2 rule 5)', () {
    test('forward only, one step; the button names the next step', () {
      expect(JobStatus.received.next, JobStatus.inProgress);
      expect(JobStatus.inProgress.next, JobStatus.ready);
      expect(JobStatus.ready.next, JobStatus.pickedUp);
      expect(JobStatus.pickedUp.next, isNull);
      expect(JobStatus.values.map((s) => s.nextAction), ['Start work', 'Mark ready', 'Picked up', null]);
      expect(JobStatus.fromWire('in_progress'), JobStatus.inProgress);
      expect(JobStatus.values.map((s) => s.label), ['Received', 'In progress', 'Ready', 'Picked up']);
    });
  });

  group('job draft (spec §2 rule 4)', () {
    test('all three fields required, trimmed, within their limits', () {
      const ok = JobDraft(customerName: 'Maria', item: 'iPhone 13', problem: 'Broken screen, touch works');
      expect(ok.isValid, isTrue);
      expect(ok.copyWith(customerName: '  ').isValid, isFalse);
      expect(ok.copyWith(item: '').isValid, isFalse);
      expect(ok.copyWith(problem: ' ').isValid, isFalse);
      expect(ok.copyWith(customerName: 'x' * 41).isValid, isFalse);
      expect(ok.copyWith(item: 'x' * 41).isValid, isFalse);
      expect(ok.copyWith(problem: 'x' * 121).isValid, isFalse);
      expect(ok.copyWith(problem: 'x' * 120).isValid, isTrue);
    });

    test('the hint says what the customer gets', () {
      expect(const JobDraft(item: 'iPhone 13').readyPreview, 'Your iPhone 13 is ready for pickup');
      expect(const JobDraft().customerOrDefault, 'the customer');
    });
  });

  group('the snackbar after a step (design/screens/07)', () {
    test('Ready with followers, without, a failed push; already moved says nothing', () {
      expect(stepMessage(AdvanceResult(job: job(), notified: 1)), (bold: 'Ready.', rest: 'Maria got a notification.'));
      expect(stepMessage(AdvanceResult(job: job(followers: 0), notified: 0)), (
        bold: 'Ready.',
        rest: 'Nobody follows this job yet.',
      ));
      expect(stepMessage(AdvanceResult(job: job(), notified: 0, failed: 1)), (
        bold: 'Ready.',
        rest: "The notification couldn't be sent.",
      ));
      expect(stepMessage(AdvanceResult(job: job(), moved: false)), isNull);
      expect(stepMessage(AdvanceResult(job: job(status: JobStatus.inProgress)))?.bold, 'Started.');
    });
  });

  group('times (spec §2 rule 10)', () {
    final now = DateTime(2026, 12, 2, 12);
    test('"Today 9:05 am", "Mon 2:30 pm", older with the date', () {
      expect(TimeFormat.time(DateTime(2026, 12, 2, 11, 42)), '11:42 am');
      expect(TimeFormat.day(DateTime(2026, 12, 2, 9, 5), now: now), 'Today 9:05 am');
      expect(TimeFormat.day(DateTime(2026, 11, 30, 14, 30), now: now), 'Mon 2:30 pm');
      expect(TimeFormat.day(DateTime(2026, 11, 18, 14, 30), now: now), 'Nov 18 2:30 pm');
      expect(TimeFormat.short(DateTime(2026, 12, 2, 11, 42), now: now), '11:42 am');
    });

    test('Ready since…', () {
      expect(TimeFormat.readySince(DateTime(2026, 12, 2, 11, 59, 30), now: now), 'Ready just now');
      expect(TimeFormat.readySince(DateTime(2026, 12, 2, 11, 42), now: now), 'Ready since 11:42 am');
      expect(TimeFormat.readySince(DateTime(2026, 12, 1, 11, 42), now: now), 'Ready since yesterday · 1 day');
      expect(TimeFormat.readySince(DateTime(2026, 11, 30, 11, 42), now: now), 'Ready since Mon · 2 days');
    });
  });
}

// ---- check_reminders
// Trigger: Schedule daily (one app) + HTTP to run it by hand.
// In:  {}
// Out: { ok, reminded }
// Every job Ready for REMINDER_MINUTES and not picked up, with no reminder yet, is claimed with ONE conditional
// UPDATE and its followers get one push, on both platforms (F6). The same check runs on every `jobs` and
// `follow` list, because schedules did not fire in this team (spec §4.1).

export const handler = async (ctx) => {
  const due = await q(ctx, ...dueQuery(ctx));
  const reminded = await remindDue(ctx, due);
  return { ok: true, reminded };
};

import type { Session } from '@supabase/supabase-js';
import {
  AlertTriangle,
  ArrowLeft,
  BarChart3,
  Calendar,
  Check,
  CheckCircle2,
  Clock,
  Compass,
  Copy,
  Eye,
  GraduationCap,
  LifeBuoy,
  Loader2,
  Lock,
  LogOut,
  Pencil,
  Plus,
  RefreshCw,
  Search,
  ShieldAlert,
  ShieldCheck,
  Trash2,
  Users,
  X,
  XCircle,
} from 'lucide-react';
import { useCallback, useEffect, useMemo, useState } from 'react';
import { isSupabaseConfigured, supabase } from '../lib/supabase';

type StatusFilter = 'pending' | 'approved' | 'rejected' | 'all';
type AdminTab =
  | 'verifications'
  | 'purge'
  | 'moderation'
  | 'events'
  | 'users'
  | 'content'
  | 'mentors'
  | 'safety'
  | 'analytics';

interface AdminUserRow {
  id: string;
  name: string;
  handle: string | null;
  email: string;
  college: string;
  year: string;
  branch: string | null;
  is_verified: boolean;
  verification_status: string;
  is_banned: boolean;
  ban_reason: string | null;
}

interface AdminStoryModRow {
  id: string;
  text: string;
  mood_tag: string | null;
  audience: string;
  is_hidden: boolean;
  hidden_reason: string | null;
  author_name: string;
  author_handle: string | null;
  created_at: string;
}

interface AdminPlanModRow {
  id: string;
  title: string;
  category: string;
  venue_name: string;
  area: string;
  plan_date: string;
  plan_time: string;
  audience: string;
  status: string;
  host_name: string;
}

interface AdminMentorRow {
  user_id: string;
  branch: string;
  topics: string[];
  bio: string;
  availability: string;
  status: string;
  name: string;
  college: string;
  year: string;
}

interface PlatformAnalytics {
  total_users: number;
  verified_users: number;
  pending_verifications: number;
  banned_users: number;
  active_stories: number;
  open_plans: number;
  pending_reports: number;
  pending_event_submissions: number;
  pending_mentors: number;
  active_sos_or_missed_walks: number;
  kudos_7d: number;
}

interface EventSubmissionRow {
  id: string;
  title: string;
  description: string;
  category: string;
  venue: string;
  date_time: string;
  organizer: string;
  registration_url: string | null;
  is_free: boolean;
  price: number;
  is_girls_only: boolean;
  status: 'pending' | 'approved' | 'rejected';
  submitter_name: string;
  created_at: string;
}

interface AdminLiveEventRow {
  id: string;
  title: string;
  description: string;
  category: string;
  organizer: string;
  venue: string;
  date_time: string;
  is_online: boolean;
  is_free: boolean;
  price: number;
  registered_count: number;
  is_girls_only: boolean;
  created_at: string;
}

const EVENT_CATEGORIES = [
  'hackathon',
  'fest',
  'workshop',
  'club',
  'sports',
  'other',
] as const;

interface EventFormState {
  id: string | null;
  title: string;
  category: string;
  organizer: string;
  venue: string;
  date_time: string;
  description: string;
  is_online: boolean;
  is_free: boolean;
  price: string;
  is_girls_only: boolean;
}

function toDateTimeLocalInput(iso?: string | null): string {
  const date = iso ? new Date(iso) : new Date(Date.now() + 86_400_000);
  if (Number.isNaN(date.getTime())) return '';
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

interface ModerationReportRow {
  id: string;
  target_type: 'story' | 'user';
  target_id: string;
  reason: string;
  status: 'pending' | 'dismissed' | 'action_taken';
  created_at: string;
  reviewed_at: string | null;
  moderator_note: string | null;
  reporter_name: string;
  reporter_handle: string | null;
  target_name: string;
  target_handle: string | null;
  story_text: string | null;
  story_hidden: boolean;
  report_count: number;
}

interface VerificationRow {
  id: string;
  user_id: string;
  name: string;
  handle: string | null;
  email: string;
  college: string;
  year: string;
  branch: string | null;
  enrollment_raw: string;
  id_card_path: string;
  status: 'pending' | 'approved' | 'rejected';
  rejection_reason: string | null;
  created_at: string;
  reviewed_at: string | null;
  duplicate_suspect: boolean;
}

interface PurgeableRow {
  id: string;
  user_id: string;
  name: string;
  status: string;
  id_card_path: string;
  reviewed_at: string;
}

const REJECT_PRESETS = [
  'ID card photo is blurry or unreadable',
  'Name or enrollment number does not match ID',
  'Please upload an official college ID card',
  'Enrollment number is cropped or missing',
];

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const LOCKOUT_STORAGE_KEY = 'bk_admin_auth_guard';
const MAX_FAILED_LOGINS = 5;
const LOCKOUT_MS = 60_000;

function readAuthGuard(): { failures: number; lockedUntil: number } {
  try {
    const raw = window.localStorage.getItem(LOCKOUT_STORAGE_KEY);
    if (!raw) return { failures: 0, lockedUntil: 0 };
    const parsed = JSON.parse(raw) as {
      failures?: unknown;
      lockedUntil?: unknown;
    };
    return {
      failures: typeof parsed.failures === 'number' ? parsed.failures : 0,
      lockedUntil:
        typeof parsed.lockedUntil === 'number' ? parsed.lockedUntil : 0,
    };
  } catch {
    return { failures: 0, lockedUntil: 0 };
  }
}

function writeAuthGuard(failures: number, lockedUntil: number): void {
  try {
    window.localStorage.setItem(
      LOCKOUT_STORAGE_KEY,
      JSON.stringify({ failures, lockedUntil }),
    );
  } catch {
    // Ignore storage quota / privacy mode failures.
  }
}

function clearAuthGuard(): void {
  try {
    window.localStorage.removeItem(LOCKOUT_STORAGE_KEY);
  } catch {
    // Ignore storage cleanup errors.
  }
}

function mapAdminError(err: unknown): string {
  const raw =
    err && typeof err === 'object' && 'message' in err
      ? String((err as { message?: unknown }).message ?? '')
      : String(err ?? '');
  const lower = raw.toLowerCase();
  if (lower.includes('not_admin') || lower.includes('not authenticated')) {
    return 'Access denied. Administrator privileges are required.';
  }
  if (lower.includes('already_reviewed')) {
    return 'This verification request was already reviewed.';
  }
  if (lower.includes('invalid_reason')) {
    return 'Rejection reason must be between 3 and 200 characters.';
  }
  if (lower.includes('request_not_found')) {
    return 'Verification request could not be found.';
  }
  if (lower.includes('invalid login credentials')) {
    return 'Incorrect email or password.';
  }
  if (lower.includes('email not confirmed')) {
    return 'Please confirm your email address before signing in.';
  }
  if (
    lower.includes('too many requests') ||
    lower.includes('rate limit') ||
    lower.includes('429')
  ) {
    return 'Too many attempts. Please wait a minute and try again.';
  }
  if (lower.includes('network') || lower.includes('failed to fetch')) {
    return 'Network error. Check your connection and try again.';
  }
  if (
    lower.includes('event title') ||
    lower.includes('organizer is required') ||
    lower.includes('venue or link') ||
    lower.includes('event not found')
  ) {
    return raw;
  }
  return 'Unable to complete this request. Please try again.';
}

function formatDate(iso: string | null): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function AdminPage() {
  const [session, setSession] = useState<Session | null>(null);
  const [checkingAuth, setCheckingAuth] = useState(true);
  const [isAdmin, setIsAdmin] = useState<boolean | null>(null);

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authLoading, setAuthLoading] = useState(false);
  const [authError, setAuthError] = useState<string | null>(null);
  const [lockoutSeconds, setLockoutSeconds] = useState(0);

  const [activeTab, setActiveTab] = useState<AdminTab>('verifications');
  const [statusFilter, setStatusFilter] = useState<StatusFilter>('pending');
  const [searchQuery, setSearchQuery] = useState('');

  const [rows, setRows] = useState<VerificationRow[]>([]);
  const [signedUrls, setSignedUrls] = useState<Record<string, string>>({});
  const [loadingList, setLoadingList] = useState(false);
  const [loadingMore, setLoadingMore] = useState(false);
  const [hasMore, setHasMore] = useState(false);
  const [busyId, setBusyId] = useState<string | null>(null);

  const [purgeRows, setPurgeRows] = useState<PurgeableRow[]>([]);
  const [loadingPurge, setLoadingPurge] = useState(false);
  const [purgingAll, setPurgingAll] = useState(false);

  const [modReports, setModReports] = useState<ModerationReportRow[]>([]);
  const [modFilter, setModFilter] = useState<'pending' | 'all'>('pending');
  const [loadingMod, setLoadingMod] = useState(false);
  const [bannedTerms, setBannedTerms] = useState<string[]>([]);
  const [newBannedTerm, setNewBannedTerm] = useState('');
  const [savingTerm, setSavingTerm] = useState(false);

  const [liveEvents, setLiveEvents] = useState<AdminLiveEventRow[]>([]);
  const [eventSubs, setEventSubs] = useState<EventSubmissionRow[]>([]);
  const [eventFilter, setEventFilter] = useState<'pending' | 'all'>('pending');
  const [loadingEvents, setLoadingEvents] = useState(false);
  const [eventModalOpen, setEventModalOpen] = useState(false);
  const [savingEvent, setSavingEvent] = useState(false);
  const [eventForm, setEventForm] = useState<EventFormState>({
    id: null,
    title: '',
    category: 'hackathon',
    organizer: '',
    venue: '',
    date_time: toDateTimeLocalInput(),
    description: '',
    is_online: false,
    is_free: true,
    price: '0',
    is_girls_only: false,
  });

  const [adminUsers, setAdminUsers] = useState<AdminUserRow[]>([]);
  const [userFilter, setUserFilter] = useState<'all' | 'verified' | 'banned' | 'unverified'>('all');
  const [userSearch, setUserSearch] = useState('');
  const [loadingUsers, setLoadingUsers] = useState(false);

  const [storiesMod, setStoriesMod] = useState<AdminStoryModRow[]>([]);
  const [plansMod, setPlansMod] = useState<AdminPlanModRow[]>([]);
  const [loadingContent, setLoadingContent] = useState(false);

  const [mentorsList, setMentorsList] = useState<AdminMentorRow[]>([]);
  const [mentorFilter, setMentorFilter] = useState<'pending' | 'all'>('pending');
  const [loadingMentors, setLoadingMentors] = useState(false);

  const [safetyIncidents, setSafetyIncidents] = useState<{
    sos_alerts: Array<{
      id: string;
      status: string;
      share_location: boolean;
      note: string;
      triggered_at: string;
      user_name: string;
      user_handle: string | null;
    }>;
    safe_walks: Array<{
      id: string;
      destination: string;
      status: string;
      walker_name: string;
      buddy_name: string;
      expected_arrival_at: string;
    }>;
  }>({ sos_alerts: [], safe_walks: [] });
  const [loadingSafety, setLoadingSafety] = useState(false);

  const [analytics, setAnalytics] = useState<PlatformAnalytics | null>(null);
  const [loadingAnalytics, setLoadingAnalytics] = useState(false);

  const [banner, setBanner] = useState<{
    type: 'success' | 'error';
    text: string;
  } | null>(null);

  const [previewModal, setPreviewModal] = useState<{
    url: string;
    name: string;
    enrollment: string;
  } | null>(null);

  const [rejectModalRow, setRejectModalRow] = useState<VerificationRow | null>(
    null,
  );
  const [rejectReason, setRejectReason] = useState('');
  const [copiedKey, setCopiedKey] = useState<string | null>(null);

  const copyValue = useCallback((key: string, value: string) => {
    if (!navigator.clipboard) return;
    void navigator.clipboard.writeText(value).then(() => {
      setCopiedKey(key);
      window.setTimeout(() => {
        setCopiedKey((prev) => (prev === key ? null : prev));
      }, 1500);
    });
  }, []);

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return;
      if (previewModal) {
        setPreviewModal(null);
      } else if (rejectModalRow) {
        setRejectModalRow(null);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [previewModal, rejectModalRow]);

  useEffect(() => {
    const syncCountdown = () => {
      const { lockedUntil } = readAuthGuard();
      const remaining = Math.max(0, Math.ceil((lockedUntil - Date.now()) / 1000));
      setLockoutSeconds(remaining);
    };
    syncCountdown();
    const timer = window.setInterval(syncCountdown, 1000);
    return () => window.clearInterval(timer);
  }, []);

  const checkAdminRole = useCallback(async (activeSession: Session | null) => {
    if (!supabase || !activeSession) {
      setIsAdmin(null);
      setCheckingAuth(false);
      return;
    }
    setCheckingAuth(true);
    try {
      // Server-side token verification instead of trusting cached client session alone.
      const { data: userData, error: userErr } = await supabase.auth.getUser();
      if (userErr || !userData.user) {
        await supabase.auth.signOut();
        setSession(null);
        setIsAdmin(null);
        return;
      }

      const { data, error } = await supabase.rpc('is_admin');
      if (error) throw error;
      setIsAdmin(Boolean(data));
    } catch {
      setIsAdmin(false);
      setBanner({
        type: 'error',
        text: 'Unable to verify administrator access.',
      });
    } finally {
      setCheckingAuth(false);
    }
  }, []);

  useEffect(() => {
    if (!supabase) {
      setCheckingAuth(false);
      return;
    }
    const client = supabase;
    let mounted = true;
    client.auth.getSession().then(({ data }) => {
      if (!mounted) return;
      setSession(data.session);
      void checkAdminRole(data.session);
    });

    const { data: sub } = client.auth.onAuthStateChange(
      (_event, nextSession) => {
        setSession(nextSession);
        void checkAdminRole(nextSession);
      },
    );

    return () => {
      mounted = false;
      sub.subscription.unsubscribe();
    };
  }, [checkAdminRole]);

  const signImages = useCallback(async (items: VerificationRow[]) => {
    if (!supabase || items.length === 0) return;
    const client = supabase;
    const entries = await Promise.all(
      items.map(async (item) => {
        if (!item.id_card_path) return [item.id, ''] as const;
        const { data, error } = await client.storage
          .from('id-cards')
          .createSignedUrl(item.id_card_path, 120);
        if (error || !data?.signedUrl) return [item.id, ''] as const;
        return [item.id, data.signedUrl] as const;
      }),
    );
    setSignedUrls((prev) => {
      const next = { ...prev };
      for (const [id, url] of entries) {
        if (url) next[id] = url;
      }
      return next;
    });
  }, []);

  const loadVerifications = useCallback(
    async (filter: StatusFilter, cursor: string | null = null) => {
      if (!supabase || !isAdmin) return;
      if (cursor) {
        setLoadingMore(true);
      } else {
        setLoadingList(true);
        setBanner(null);
      }
      try {
        const { data, error } = await supabase.rpc(
          'admin_list_verifications',
          {
            p_status: filter,
            p_cursor: cursor,
          },
        );
        if (error) throw error;
        const fetched = (data ?? []) as VerificationRow[];
        setHasMore(fetched.length === 50);
        if (cursor) {
          setRows((prev) => {
            const seen = new Set(prev.map((r) => r.id));
            const merged = [...prev];
            for (const r of fetched) {
              if (!seen.has(r.id)) merged.push(r);
            }
            return merged;
          });
        } else {
          setRows(fetched);
        }
        void signImages(fetched);
      } catch (err) {
        setBanner({ type: 'error', text: mapAdminError(err) });
      } finally {
        setLoadingList(false);
        setLoadingMore(false);
      }
    },
    [isAdmin, signImages],
  );

  const loadPurgeable = useCallback(async () => {
    if (!supabase || !isAdmin) return;
    setLoadingPurge(true);
    try {
      const { data, error } = await supabase.rpc(
        'admin_list_purgeable_photos',
      );
      if (error) throw error;
      setPurgeRows((data ?? []) as PurgeableRow[]);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setLoadingPurge(false);
    }
  }, [isAdmin]);

  const loadModeration = useCallback(async (filter: 'pending' | 'all') => {
    if (!supabase || !isAdmin) return;
    setLoadingMod(true);
    try {
      const [{ data: reportsData, error: repErr }, { data: termsData, error: termErr }] =
        await Promise.all([
          supabase.rpc('admin_list_moderation_reports', { p_status: filter }),
          supabase.rpc('admin_list_banned_terms'),
        ]);
      if (repErr) throw repErr;
      if (termErr) throw termErr;
      setModReports((reportsData ?? []) as ModerationReportRow[]);
      setBannedTerms(
        ((termsData ?? []) as Array<{ term: string }>).map((t) => t.term),
      );
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setLoadingMod(false);
    }
  }, [isAdmin]);

  const handleReviewModReport = async (
    reportId: string,
    action: 'dismiss' | 'hide_story' | 'action_taken',
  ) => {
    if (!supabase || busyId) return;
    setBusyId(reportId);
    setBanner(null);
    try {
      const { error } = await supabase.rpc('admin_review_moderation_report', {
        p_report_id: reportId,
        p_action: action,
        p_note: '',
      });
      if (error) throw error;
      setBanner({
        type: 'success',
        text:
          action === 'dismiss'
            ? 'Report dismissed and content restored.'
            : 'Moderation action recorded.',
      });
      await loadModeration(modFilter);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setBusyId(null);
    }
  };

  const handleAddBannedTerm = async (e: React.FormEvent) => {
    e.preventDefault();
    const clean = newBannedTerm.trim().toLowerCase();
    if (!supabase || savingTerm || clean.length < 2) return;
    setSavingTerm(true);
    try {
      const { error } = await supabase
        .from('banned_terms')
        .insert({ term: clean });
      if (error) throw error;
      setNewBannedTerm('');
      await loadModeration(modFilter);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setSavingTerm(false);
    }
  };

  const handleRemoveBannedTerm = async (term: string) => {
    if (!supabase || savingTerm) return;
    setSavingTerm(true);
    try {
      const { error } = await supabase
        .from('banned_terms')
        .delete()
        .eq('term', term);
      if (error) throw error;
      await loadModeration(modFilter);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setSavingTerm(false);
    }
  };

  const loadEventSubmissions = useCallback(async (filter: 'pending' | 'all') => {
    if (!supabase || !isAdmin) return;
    setLoadingEvents(true);
    try {
      const [{ data: liveData, error: liveErr }, { data: subsData, error: subsErr }] =
        await Promise.all([
          supabase.rpc('admin_list_events'),
          supabase.rpc('admin_list_event_submissions', { p_status: filter }),
        ]);
      if (liveErr) throw liveErr;
      if (subsErr) throw subsErr;
      setLiveEvents((liveData ?? []) as AdminLiveEventRow[]);
      setEventSubs((subsData ?? []) as EventSubmissionRow[]);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setLoadingEvents(false);
    }
  }, [isAdmin]);

  const openAddEventModal = () => {
    setEventForm({
      id: null,
      title: '',
      category: 'hackathon',
      organizer: '',
      venue: '',
      date_time: toDateTimeLocalInput(),
      description: '',
      is_online: false,
      is_free: true,
      price: '0',
      is_girls_only: false,
    });
    setEventModalOpen(true);
  };

  const openEditEventModal = (ev: AdminLiveEventRow) => {
    setEventForm({
      id: ev.id,
      title: ev.title,
      category: EVENT_CATEGORIES.includes(ev.category as (typeof EVENT_CATEGORIES)[number])
        ? ev.category
        : 'other',
      organizer: ev.organizer,
      venue: ev.venue,
      date_time: toDateTimeLocalInput(ev.date_time),
      description: ev.description,
      is_online: ev.is_online,
      is_free: ev.is_free,
      price: String(ev.price ?? 0),
      is_girls_only: ev.is_girls_only,
    });
    setEventModalOpen(true);
  };

  const handleSaveEvent = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!supabase || savingEvent) return;
    const parsedDate = eventForm.date_time ? new Date(eventForm.date_time) : new Date();
    if (Number.isNaN(parsedDate.getTime())) {
      setBanner({ type: 'error', text: 'Please pick a valid event date and time.' });
      return;
    }
    setSavingEvent(true);
    setBanner(null);
    try {
      const numericPrice = eventForm.is_free
        ? 0
        : Math.max(0, Number.parseInt(eventForm.price || '0', 10) || 0);
      const { error } = await supabase.rpc('admin_upsert_event', {
        p_id: eventForm.id,
        p_title: eventForm.title.trim(),
        p_description: eventForm.description.trim(),
        p_category: eventForm.category,
        p_organizer: eventForm.organizer.trim(),
        p_venue: eventForm.venue.trim(),
        p_date_time: parsedDate.toISOString(),
        p_is_online: eventForm.is_online,
        p_is_free: eventForm.is_free,
        p_price: numericPrice,
        p_is_girls_only: eventForm.is_girls_only,
      });
      if (error) throw error;
      setEventModalOpen(false);
      setBanner({
        type: 'success',
        text: eventForm.id
          ? 'Event updated on the live app feed.'
          : 'New event added to the live app feed!',
      });
      await loadEventSubmissions(eventFilter);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setSavingEvent(false);
    }
  };

  const handleRemoveLiveEvent = async (ev: AdminLiveEventRow) => {
    if (!supabase || busyId) return;
    if (!window.confirm(`Remove "${ev.title}" from the app's Events tab?`)) {
      return;
    }
    setBusyId(ev.id);
    setBanner(null);
    try {
      const { error } = await supabase.rpc('admin_remove_event', {
        p_id: ev.id,
      });
      if (error) throw error;
      setBanner({
        type: 'success',
        text: `"${ev.title}" removed from the live Events tab.`,
      });
      await loadEventSubmissions(eventFilter);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setBusyId(null);
    }
  };

  const handleReviewEventSub = async (id: string, approve: boolean) => {
    if (!supabase || busyId) return;
    setBusyId(id);
    setBanner(null);
    try {
      const { error } = await supabase.rpc('admin_review_event_submission', {
        p_id: id,
        p_approve: approve,
        p_reason: approve ? null : 'Does not meet community event guidelines',
      });
      if (error) throw error;
      setBanner({
        type: 'success',
        text: approve ? 'Event approved and published!' : 'Event submission rejected.',
      });
      await loadEventSubmissions(eventFilter);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setBusyId(null);
    }
  };

  const loadUsers = useCallback(
    async (query: string, filter: 'all' | 'verified' | 'banned' | 'unverified') => {
      if (!supabase || !isAdmin) return;
      setLoadingUsers(true);
      try {
        const { data, error } = await supabase.rpc('admin_list_users', {
          p_query: query,
          p_filter: filter,
        });
        if (error) throw error;
        setAdminUsers((data ?? []) as AdminUserRow[]);
      } catch (err) {
        setBanner({ type: 'error', text: mapAdminError(err) });
      } finally {
        setLoadingUsers(false);
      }
    },
    [isAdmin],
  );

  const loadContentMod = useCallback(async () => {
    if (!supabase || !isAdmin) return;
    setLoadingContent(true);
    try {
      const [{ data: sData, error: sErr }, { data: pData, error: pErr }] = await Promise.all([
        supabase.rpc('admin_list_stories_mod'),
        supabase.rpc('admin_list_plans_mod'),
      ]);
      if (sErr) throw sErr;
      if (pErr) throw pErr;
      setStoriesMod((sData ?? []) as AdminStoryModRow[]);
      setPlansMod((pData ?? []) as AdminPlanModRow[]);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setLoadingContent(false);
    }
  }, [isAdmin]);

  const loadMentors = useCallback(
    async (filter: 'pending' | 'all') => {
      if (!supabase || !isAdmin) return;
      setLoadingMentors(true);
      try {
        const { data, error } = await supabase.rpc('admin_list_mentors', {
          p_status: filter,
        });
        if (error) throw error;
        setMentorsList((data ?? []) as AdminMentorRow[]);
      } catch (err) {
        setBanner({ type: 'error', text: mapAdminError(err) });
      } finally {
        setLoadingMentors(false);
      }
    },
    [isAdmin],
  );

  const loadSafety = useCallback(async () => {
    if (!supabase || !isAdmin) return;
    setLoadingSafety(true);
    try {
      const { data, error } = await supabase.rpc('admin_list_safety_incidents');
      if (error) throw error;
      setSafetyIncidents(
        (data as typeof safetyIncidents | null) ?? { sos_alerts: [], safe_walks: [] },
      );
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setLoadingSafety(false);
    }
  }, [isAdmin]);

  const loadAnalytics = useCallback(async () => {
    if (!supabase || !isAdmin) return;
    setLoadingAnalytics(true);
    try {
      const { data, error } = await supabase.rpc('admin_get_platform_analytics');
      if (error) throw error;
      setAnalytics((data as PlatformAnalytics | null) ?? null);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setLoadingAnalytics(false);
    }
  }, [isAdmin]);

  useEffect(() => {
    if (!isAdmin) return;
    if (activeTab === 'verifications') {
      void loadVerifications(statusFilter, null);
    } else if (activeTab === 'purge') {
      void loadPurgeable();
    } else if (activeTab === 'events') {
      void loadEventSubmissions(eventFilter);
    } else if (activeTab === 'users') {
      void loadUsers(userSearch, userFilter);
    } else if (activeTab === 'content') {
      void loadContentMod();
    } else if (activeTab === 'mentors') {
      void loadMentors(mentorFilter);
    } else if (activeTab === 'safety') {
      void loadSafety();
    } else if (activeTab === 'analytics') {
      void loadAnalytics();
    } else {
      void loadModeration(modFilter);
    }
  }, [
    activeTab,
    eventFilter,
    isAdmin,
    loadAnalytics,
    loadContentMod,
    loadEventSubmissions,
    loadMentors,
    loadModeration,
    loadPurgeable,
    loadSafety,
    loadUsers,
    loadVerifications,
    mentorFilter,
    modFilter,
    statusFilter,
    userFilter,
    userSearch,
  ]);

  const handleSignIn = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!supabase || authLoading) return;

    const guard = readAuthGuard();
    if (guard.lockedUntil > Date.now()) {
      const waitSec = Math.ceil((guard.lockedUntil - Date.now()) / 1000);
      setLockoutSeconds(waitSec);
      setAuthError(`Too many failed attempts. Try again in ${waitSec}s.`);
      return;
    }

    const cleanEmail = email.trim().toLowerCase();
    if (!EMAIL_PATTERN.test(cleanEmail) || cleanEmail.length > 254) {
      setAuthError('Please enter a valid email address.');
      return;
    }
    if (password.length < 6 || password.length > 128) {
      setAuthError('Password must be between 6 and 128 characters.');
      return;
    }

    setAuthError(null);
    setAuthLoading(true);
    try {
      const { error } = await supabase.auth.signInWithPassword({
        email: cleanEmail,
        password,
      });
      if (error) throw error;
      clearAuthGuard();
      setLockoutSeconds(0);
      setPassword('');
    } catch (err) {
      const nextFailures = guard.failures + 1;
      if (nextFailures >= MAX_FAILED_LOGINS) {
        const until = Date.now() + LOCKOUT_MS;
        writeAuthGuard(nextFailures, until);
        setLockoutSeconds(Math.ceil(LOCKOUT_MS / 1000));
        setAuthError('Too many failed login attempts. Locked for 60 seconds.');
      } else {
        writeAuthGuard(nextFailures, 0);
        setAuthError(mapAdminError(err));
      }
    } finally {
      setAuthLoading(false);
    }
  };

  const handleSignOut = async () => {
    if (supabase) {
      await supabase.auth.signOut();
    }
    setRows([]);
    setPurgeRows([]);
    setSignedUrls({});
    setBanner(null);
    setIsAdmin(null);
  };

  const handleApprove = async (row: VerificationRow) => {
    if (!supabase || busyId) return;
    setBusyId(row.id);
    setBanner(null);
    try {
      const { error } = await supabase.rpc('admin_review_verification', {
        p_request_id: row.id,
        p_approve: true,
        p_reason: null,
      });
      if (error) throw error;
      setBanner({
        type: 'success',
        text: `Approved ${row.name} (${row.enrollment_raw}).`,
      });
      await loadVerifications(statusFilter, null);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setBusyId(null);
    }
  };

  const submitReject = async () => {
    if (!supabase || !rejectModalRow || busyId) return;
    const clean = rejectReason.trim();
    if (clean.length < 3 || clean.length > 200) {
      setBanner({
        type: 'error',
        text: 'Rejection reason must be between 3 and 200 characters.',
      });
      return;
    }
    setBusyId(rejectModalRow.id);
    setBanner(null);
    try {
      const { error } = await supabase.rpc('admin_review_verification', {
        p_request_id: rejectModalRow.id,
        p_approve: false,
        p_reason: clean,
      });
      if (error) throw error;
      setBanner({
        type: 'success',
        text: `Rejected ${rejectModalRow.name}.`,
      });
      setRejectModalRow(null);
      setRejectReason('');
      await loadVerifications(statusFilter, null);
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setBusyId(null);
    }
  };

  const handlePurgeOne = async (row: PurgeableRow) => {
    if (!supabase || busyId || purgingAll) return;
    setBusyId(row.id);
    setBanner(null);
    try {
      if (row.id_card_path) {
        const { error: rmErr } = await supabase.storage
          .from('id-cards')
          .remove([row.id_card_path]);
        if (rmErr) throw rmErr;
      }
      const { error } = await supabase.rpc('admin_mark_photo_purged', {
        p_request_id: row.id,
      });
      if (error) throw error;
      setPurgeRows((prev) => prev.filter((item) => item.id !== row.id));
      setBanner({
        type: 'success',
        text: `Purged ID photo for ${row.name}.`,
      });
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setBusyId(null);
    }
  };

  const handlePurgeAll = async () => {
    if (!supabase || purgingAll || purgeRows.length === 0) return;
    setPurgingAll(true);
    setBanner(null);
    let purgedCount = 0;
    try {
      for (const row of purgeRows) {
        if (row.id_card_path) {
          const { error: rmErr } = await supabase.storage
            .from('id-cards')
            .remove([row.id_card_path]);
          if (rmErr) continue;
        }
        const { error } = await supabase.rpc('admin_mark_photo_purged', {
          p_request_id: row.id,
        });
        if (!error) purgedCount += 1;
      }
      await loadPurgeable();
      setBanner({
        type: 'success',
        text: `Purged ${purgedCount} expired ID card photo(s).`,
      });
    } catch (err) {
      setBanner({ type: 'error', text: mapAdminError(err) });
    } finally {
      setPurgingAll(false);
    }
  };

  const queueStats = useMemo(() => {
    let pending = 0;
    let approved = 0;
    let rejected = 0;
    let duplicates = 0;
    for (const r of rows) {
      if (r.status === 'pending') pending += 1;
      else if (r.status === 'approved') approved += 1;
      else if (r.status === 'rejected') rejected += 1;
      if (r.duplicate_suspect) duplicates += 1;
    }
    return { pending, approved, rejected, duplicates };
  }, [rows]);

  const filteredRows = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return rows;
    return rows.filter((r) =>
      [r.name, r.handle ?? '', r.email, r.college, r.enrollment_raw]
        .join(' ')
        .toLowerCase()
        .includes(q),
    );
  }, [rows, searchQuery]);

  const activeNavMeta = useMemo(() => {
    const map: Record<
      AdminTab,
      { label: string; subtitle: string }
    > = {
      verifications: {
        label: 'Verification Queue',
        subtitle:
          'Review uploaded college ID cards, flag duplicates, and approve campus access.',
      },
      purge: {
        label: '30-Day Photo Purge',
        subtitle:
          'Privacy compliance queue — delete expired student ID images older than 30 days.',
      },
      moderation: {
        label: 'Moderation & Filters',
        subtitle:
          'Resolve story/user safety flags and manage blocked campus words.',
      },
      events: {
        label: 'Events & Submissions',
        subtitle:
          'Add, edit, or remove live campus events and review organizer submissions.',
      },
      users: {
        label: 'Student Directory',
        subtitle:
          'Search verified or banned student accounts across campuses.',
      },
      content: {
        label: 'Stories & Plans',
        subtitle:
          'Inspect live campus stories and active meetup plans for community quality.',
      },
      mentors: {
        label: 'Senior Mentors',
        subtitle:
          'Approve verified seniors and review Ask a Senior mentor profiles.',
      },
      safety: {
        label: 'Safety & SOS Alerts',
        subtitle:
          'Monitor active campus SOS beacons and Safe Walk check-in statuses.',
      },
      analytics: {
        label: 'Platform Analytics',
        subtitle:
          'Real-time pulse across signups, verifications, open plans, and engagement.',
      },
    };
    return map[activeTab];
  }, [activeTab]);

  const isAnyTabLoading =
    loadingList ||
    loadingPurge ||
    loadingMod ||
    loadingEvents ||
    loadingUsers ||
    loadingContent ||
    loadingMentors ||
    loadingSafety ||
    loadingAnalytics;

  const refreshCurrentTab = useCallback(() => {
    if (activeTab === 'verifications') void loadVerifications(statusFilter, null);
    else if (activeTab === 'purge') void loadPurgeable();
    else if (activeTab === 'events') void loadEventSubmissions(eventFilter);
    else if (activeTab === 'users') void loadUsers(userSearch, userFilter);
    else if (activeTab === 'content') void loadContentMod();
    else if (activeTab === 'mentors') void loadMentors(mentorFilter);
    else if (activeTab === 'safety') void loadSafety();
    else if (activeTab === 'analytics') void loadAnalytics();
    else void loadModeration(modFilter);
  }, [
    activeTab,
    eventFilter,
    loadAnalytics,
    loadContentMod,
    loadEventSubmissions,
    loadMentors,
    loadModeration,
    loadPurgeable,
    loadSafety,
    loadUsers,
    loadVerifications,
    mentorFilter,
    modFilter,
    statusFilter,
    userFilter,
    userSearch,
  ]);

  const adminNavItems = useMemo(
    () =>
      [
        {
          id: 'verifications' as const,
          label: 'Verifications',
          badge: queueStats.pending > 0 ? queueStats.pending : null,
          Icon: ShieldCheck,
        },
        {
          id: 'events' as const,
          label: 'Events',
          badge: liveEvents.length > 0 ? liveEvents.length : null,
          Icon: Calendar,
        },
        {
          id: 'users' as const,
          label: 'Users',
          badge: null,
          Icon: Users,
        },
        {
          id: 'moderation' as const,
          label: 'Moderation',
          badge: modReports.filter((r) => r.status === 'pending').length || null,
          Icon: ShieldAlert,
        },
        {
          id: 'content' as const,
          label: 'Stories & Plans',
          badge: null,
          Icon: Compass,
        },
        {
          id: 'mentors' as const,
          label: 'Mentors',
          badge: null,
          Icon: GraduationCap,
        },
        {
          id: 'safety' as const,
          label: 'Safety & SOS',
          badge: safetyIncidents.sos_alerts.length || null,
          Icon: LifeBuoy,
        },
        {
          id: 'purge' as const,
          label: '30-Day Purge',
          badge: purgeRows.length || null,
          Icon: Trash2,
        },
        {
          id: 'analytics' as const,
          label: 'Analytics',
          badge: null,
          Icon: BarChart3,
        },
      ] as const,
    [liveEvents.length, modReports, purgeRows.length, queueStats.pending, safetyIncidents.sos_alerts.length],
  );

  return (
    <div className="relative min-h-screen overflow-x-clip bg-[#F6F4FF] text-[#24143F]">
      <div className="pointer-events-none fixed inset-0 -z-0 overflow-hidden">
        <div className="absolute -top-28 -left-24 h-96 w-96 rounded-full bg-[#6842F5]/14 blur-3xl" />
        <div className="absolute top-1/4 -right-24 h-80 w-80 rounded-full bg-[#EC4899]/10 blur-3xl" />
        <div className="absolute bottom-0 left-1/3 h-80 w-80 rounded-full bg-[#FFAA6C]/12 blur-3xl" />
      </div>

      <header className="glass-surface sticky top-0 z-30 border-b border-[#D9D0FF]/75">
        <div className="mx-auto flex max-w-7xl items-center justify-between gap-4 px-4 py-3 sm:px-6">
          <div className="flex items-center gap-3">
            <a
              href="/"
              className="inline-flex h-10 w-10 items-center justify-center rounded-xl border border-[#D9D0FF] bg-white/85 text-[#24143F] shadow-xs transition hover:bg-[#EEE9FF]"
              title="Back to Bunkkerrs"
            >
              <ArrowLeft className="h-4 w-4" />
            </a>
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="font-['Poppins'] text-base font-bold tracking-tight sm:text-lg">
                  Bunkkerrs Console
                </span>
                <span className="inline-flex items-center gap-1 rounded-full bg-[#EEE9FF] px-2.5 py-0.5 text-[11px] font-bold text-[#6842F5]">
                  <span className="h-1.5 w-1.5 rounded-full bg-emerald-500" />
                  Protected Admin
                </span>
              </div>
              <p className="text-xs text-[#24143F]/65">
                {session?.user?.email
                  ? `Signed in as ${session.user.email}`
                  : 'Authorized moderators only'}
              </p>
            </div>
          </div>

          {session && (
            <div className="flex items-center gap-2.5">
              {isAdmin === true && (
                <button
                  type="button"
                  onClick={refreshCurrentTab}
                  disabled={isAnyTabLoading}
                  className="hidden min-h-[40px] items-center gap-1.5 rounded-xl border border-[#D9D0FF] bg-white/85 px-3.5 py-2 text-xs font-semibold text-[#24143F] transition hover:bg-white disabled:opacity-50 sm:inline-flex"
                >
                  <RefreshCw
                    className={`h-3.5 w-3.5 ${isAnyTabLoading ? 'animate-spin' : ''}`}
                  />
                  Refresh
                </button>
              )}
              <button
                type="button"
                onClick={handleSignOut}
                className="inline-flex min-h-[40px] items-center gap-2 rounded-xl border border-[#D9D0FF] bg-white/85 px-3.5 py-2 text-xs font-semibold text-[#24143F] transition hover:bg-white sm:text-sm"
              >
                <LogOut className="h-4 w-4" />
                <span>Sign out</span>
              </button>
            </div>
          )}
        </div>
      </header>

      <main className="relative z-10 mx-auto max-w-7xl px-4 py-6 sm:px-6 lg:py-8">
        {!isSupabaseConfigured && (
          <div className="glass-surface mx-auto mt-10 max-w-md rounded-3xl border border-rose-200 p-8 text-center">
            <ShieldAlert className="mx-auto h-8 w-8 text-rose-600" />
            <h1 className="mt-3 font-['Poppins'] text-lg font-bold">
              Admin console unavailable
            </h1>
            <p className="mt-1.5 text-sm text-[#24143F]/70">
              Service configuration is missing in this environment.
            </p>
          </div>
        )}

        {isSupabaseConfigured && banner && (
          <div
            className={`mb-6 flex items-center justify-between gap-3 rounded-2xl border px-4 py-3 text-sm font-medium backdrop-blur-md ${
              banner.type === 'success'
                ? 'border-emerald-200 bg-emerald-50/90 text-emerald-900'
                : 'border-rose-200 bg-rose-50/90 text-rose-900'
            }`}
          >
            <span>{banner.text}</span>
            <button
              type="button"
              onClick={() => setBanner(null)}
              className="rounded-lg p-1 hover:bg-black/5"
            >
              <X className="h-4 w-4" />
            </button>
          </div>
        )}

        {isSupabaseConfigured && checkingAuth && (
          <div className="glass-surface mx-auto mt-16 flex max-w-md flex-col items-center rounded-3xl p-10 text-center">
            <Loader2 className="h-8 w-8 animate-spin text-[#6842F5]" />
            <p className="mt-4 text-sm font-medium text-[#24143F]/75">
              Verifying administrator session...
            </p>
          </div>
        )}

        {isSupabaseConfigured && !checkingAuth && !session && (
          <div className="glass-surface mx-auto mt-8 max-w-md rounded-3xl p-7 sm:p-8">
            <div className="mb-6 flex h-12 w-12 items-center justify-center rounded-2xl bg-gradient-to-br from-[#6842F5] to-[#EC4899] text-white shadow-md shadow-[#6842F5]/20">
              <Lock className="h-5 w-5" />
            </div>
            <h1 className="font-['Poppins'] text-2xl font-bold">
              Admin Sign In
            </h1>
            <p className="mt-1.5 text-sm text-[#24143F]/70">
              Restricted area. Sign in with an authorized moderator account.
            </p>

            {authError && (
              <div className="mt-4 rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2.5 text-sm text-rose-800">
                {authError}
              </div>
            )}

            <form onSubmit={handleSignIn} className="mt-6 space-y-4">
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-[#24143F]/70">
                  Email address
                </label>
                <input
                  type="email"
                  required
                  maxLength={254}
                  autoComplete="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="admin@example.com"
                  className="w-full rounded-xl border border-[#D9D0FF] bg-[#F8F6FF] px-3.5 py-2.5 text-sm outline-none transition focus:border-[#6842F5] focus:bg-white"
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-[#24143F]/70">
                  Password
                </label>
                <input
                  type="password"
                  required
                  minLength={6}
                  maxLength={128}
                  autoComplete="current-password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Enter your password"
                  className="w-full rounded-xl border border-[#D9D0FF] bg-[#F8F6FF] px-3.5 py-2.5 text-sm outline-none transition focus:border-[#6842F5] focus:bg-white"
                />
              </div>

              <button
                type="submit"
                disabled={authLoading || lockoutSeconds > 0}
                className="app-glow-button flex min-h-[48px] w-full items-center justify-center gap-2 rounded-xl px-4 py-3 text-sm font-semibold text-white transition disabled:opacity-60"
              >
                {authLoading ? (
                  <>
                    <Loader2 className="h-4 w-4 animate-spin" />
                    Signing in...
                  </>
                ) : lockoutSeconds > 0 ? (
                  `Locked (${lockoutSeconds}s)`
                ) : (
                  'Sign in to Admin Panel'
                )}
              </button>
            </form>
          </div>
        )}

        {isSupabaseConfigured &&
          !checkingAuth &&
          session &&
          isAdmin === false && (
            <div className="glass-surface mx-auto mt-10 max-w-lg rounded-3xl border border-amber-200 p-8">
              <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-2xl bg-amber-100 text-amber-700">
                <ShieldAlert className="h-6 w-6" />
              </div>
              <h2 className="font-['Poppins'] text-xl font-bold">
                Access denied
              </h2>
              <p className="mt-2 text-sm text-[#24143F]/75">
                Your account does not have administrator privileges for this
                console.
              </p>
              <div className="mt-5 flex flex-wrap gap-3">
                <button
                  type="button"
                  onClick={() => void checkAdminRole(session)}
                  className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-[#6842F5] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[#5B3CE8]"
                >
                  <RefreshCw className="h-4 w-4" />
                  Re-check access
                </button>
                <button
                  type="button"
                  onClick={handleSignOut}
                  className="inline-flex min-h-[44px] items-center gap-2 rounded-xl border border-[#D9D0FF] bg-white/85 px-4 py-2.5 text-sm font-semibold text-[#24143F]"
                >
                  Sign out
                </button>
              </div>
            </div>
          )}

        {isSupabaseConfigured && !checkingAuth && session && isAdmin === true && (
          <div className="lg:grid lg:grid-cols-[248px_minmax(0,1fr)] lg:items-start lg:gap-7">
            {/* Desktop Sticky Sidebar */}
            <aside className="sticky top-24 hidden lg:block">
              <div className="glass-surface space-y-1.5 rounded-3xl p-3 shadow-sm">
                <p className="px-3 pt-1 pb-2 text-[11px] font-bold uppercase tracking-wider text-[#24143F]/45">
                  Workspace
                </p>
                {adminNavItems.map(({ id, label, badge, Icon }) => {
                  const active = activeTab === id;
                  return (
                    <button
                      key={id}
                      type="button"
                      onClick={() => setActiveTab(id)}
                      className={`flex w-full items-center justify-between gap-2.5 rounded-2xl px-3.5 py-2.5 text-left text-sm font-semibold whitespace-nowrap transition ${
                        active
                          ? 'bg-gradient-to-r from-[#6842F5] to-[#7C5CFF] text-white shadow-md shadow-[#6842F5]/20'
                          : 'text-[#24143F]/75 hover:bg-white/80 hover:text-[#24143F]'
                      }`}
                    >
                      <span className="inline-flex items-center gap-2.5 truncate">
                        <Icon className="h-4 w-4 shrink-0" />
                        <span className="truncate">{label}</span>
                      </span>
                      {badge !== null && (
                        <span
                          className={`rounded-full px-2 py-0.5 text-[11px] font-bold tabular-nums ${
                            active
                              ? 'bg-white/25 text-white'
                              : 'bg-[#EEE9FF] text-[#6842F5]'
                          }`}
                        >
                          {badge}
                        </span>
                      )}
                    </button>
                  );
                })}
              </div>
            </aside>

            <div className="min-w-0 space-y-5">
              {/* Mobile & Tablet Single-line Scrollable Nav Pills */}
              <div className="glass-surface no-scrollbar flex items-center gap-1.5 overflow-x-auto rounded-2xl p-1.5 lg:hidden">
                {adminNavItems.map(({ id, label, badge, Icon }) => {
                  const active = activeTab === id;
                  return (
                    <button
                      key={id}
                      type="button"
                      onClick={() => setActiveTab(id)}
                      className={`inline-flex min-h-[40px] shrink-0 items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-semibold whitespace-nowrap transition ${
                        active
                          ? 'bg-[#6842F5] text-white shadow-sm'
                          : 'text-[#24143F]/75 hover:bg-white/75'
                      }`}
                    >
                      <Icon className="h-3.5 w-3.5 shrink-0" />
                      <span>{label}</span>
                      {badge !== null && (
                        <span
                          className={`rounded-full px-1.5 py-0.5 text-[10px] font-bold ${
                            active
                              ? 'bg-white/25 text-white'
                              : 'bg-[#EEE9FF] text-[#6842F5]'
                          }`}
                        >
                          {badge}
                        </span>
                      )}
                    </button>
                  );
                })}
              </div>

              {/* Active Tab Title + Integrated Refresh Bar */}
              <div className="glass-surface flex flex-wrap items-center justify-between gap-4 rounded-3xl px-5 py-4">
                <div>
                  <h1 className="font-['Poppins'] text-lg font-bold tracking-tight text-[#24143F] sm:text-xl">
                    {activeNavMeta.label}
                  </h1>
                  <p className="mt-0.5 text-xs text-[#24143F]/65 sm:text-sm">
                    {activeNavMeta.subtitle}
                  </p>
                </div>

                <button
                  type="button"
                  onClick={refreshCurrentTab}
                  disabled={isAnyTabLoading}
                  className="inline-flex min-h-[40px] items-center gap-2 rounded-xl border border-[#D9D0FF] bg-white px-3.5 py-2 text-xs font-semibold text-[#24143F] shadow-2xs transition hover:bg-[#F8F6FF] disabled:opacity-50 sm:hidden"
                >
                  <RefreshCw
                    className={`h-3.5 w-3.5 ${isAnyTabLoading ? 'animate-spin' : ''}`}
                  />
                  Refresh
                </button>
              </div>

            {activeTab === 'verifications' && (
              <>
                <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
                  <div className="bento-peach rounded-2xl border border-[#FCD9BD] p-4 shadow-xs transition hover:-translate-y-0.5">
                    <div className="flex items-center justify-between">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#9A3412]/80">
                        Pending
                      </p>
                      <span className="inline-flex h-7 w-7 items-center justify-center rounded-xl bg-amber-500/15 text-amber-700">
                        <Clock className="h-3.5 w-3.5" />
                      </span>
                    </div>
                    <p className="mt-2 font-['Poppins'] text-2xl font-bold tabular-nums text-[#24143F]">
                      {queueStats.pending}
                    </p>
                  </div>
                  <div className="bento-mint rounded-2xl border border-[#A7F3D0] p-4 shadow-xs transition hover:-translate-y-0.5">
                    <div className="flex items-center justify-between">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#065F46]/80">
                        Approved
                      </p>
                      <span className="inline-flex h-7 w-7 items-center justify-center rounded-xl bg-emerald-500/15 text-emerald-700">
                        <CheckCircle2 className="h-3.5 w-3.5" />
                      </span>
                    </div>
                    <p className="mt-2 font-['Poppins'] text-2xl font-bold tabular-nums text-[#24143F]">
                      {queueStats.approved}
                    </p>
                  </div>
                  <div className="bento-lavender rounded-2xl border border-[#D9D0FF] p-4 shadow-xs transition hover:-translate-y-0.5">
                    <div className="flex items-center justify-between">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#5B21B6]/80">
                        Rejected
                      </p>
                      <span className="inline-flex h-7 w-7 items-center justify-center rounded-xl bg-violet-500/15 text-violet-700">
                        <XCircle className="h-3.5 w-3.5" />
                      </span>
                    </div>
                    <p className="mt-2 font-['Poppins'] text-2xl font-bold tabular-nums text-[#24143F]">
                      {queueStats.rejected}
                    </p>
                  </div>
                  <div className="rounded-2xl border border-rose-200 bg-gradient-to-br from-rose-50 to-pink-50 p-4 shadow-xs transition hover:-translate-y-0.5">
                    <div className="flex items-center justify-between">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-rose-700">
                        Duplicates
                      </p>
                      <span className="inline-flex h-7 w-7 items-center justify-center rounded-xl bg-rose-500/15 text-rose-700">
                        <AlertTriangle className="h-3.5 w-3.5" />
                      </span>
                    </div>
                    <p className="mt-2 font-['Poppins'] text-2xl font-bold tabular-nums text-rose-900">
                      {queueStats.duplicates}
                    </p>
                  </div>
                </div>

                <div className="glass-surface flex flex-col gap-3 rounded-2xl p-3.5 sm:flex-row sm:items-center sm:justify-between">
                  <div className="flex flex-wrap gap-1.5">
                    {(
                      [
                        ['pending', 'Pending'],
                        ['approved', 'Approved'],
                        ['rejected', 'Rejected'],
                        ['all', 'All'],
                      ] as const
                    ).map(([value, label]) => (
                      <button
                        key={value}
                        type="button"
                        onClick={() => setStatusFilter(value)}
                        className={`min-h-[40px] rounded-xl px-3.5 py-2 text-xs font-semibold transition sm:text-sm ${
                          statusFilter === value
                            ? 'bg-[#24143F] text-white shadow-sm'
                            : 'bg-white/75 text-[#24143F]/75 hover:bg-white'
                        }`}
                      >
                        {label}
                      </button>
                    ))}
                  </div>

                  <div className="relative w-full sm:max-w-xs">
                    <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-[#24143F]/45" />
                    <input
                      type="text"
                      maxLength={80}
                      value={searchQuery}
                      onChange={(e) => setSearchQuery(e.target.value)}
                      placeholder="Search name, email, college, roll no..."
                      className="w-full rounded-xl border border-[#D9D0FF] bg-white/85 py-2.5 pr-3 pl-9 text-sm outline-none focus:border-[#6842F5] focus:bg-white"
                    />
                  </div>
                </div>

                {loadingList ? (
                  <div className="grid gap-4">
                    {[0, 1, 2].map((skeletonIdx) => (
                      <div
                        key={skeletonIdx}
                        className="glass-surface animate-pulse rounded-3xl p-5 sm:p-6"
                      >
                        <div className="flex flex-col gap-5 lg:flex-row">
                          <div className="h-44 w-full rounded-2xl bg-[#E9E2FF]/75 lg:w-72" />
                          <div className="flex-1 space-y-3 py-1">
                            <div className="h-5 w-48 rounded-lg bg-[#E9E2FF]/80" />
                            <div className="h-4 w-64 rounded-lg bg-[#EEE9FF]" />
                            <div className="grid grid-cols-2 gap-3 pt-2">
                              <div className="h-10 rounded-xl bg-white/80" />
                              <div className="h-10 rounded-xl bg-white/80" />
                            </div>
                          </div>
                        </div>
                      </div>
                    ))}
                  </div>
                ) : filteredRows.length === 0 ? (
                  <div className="glass-surface rounded-3xl p-12 text-center">
                    <div className="mx-auto mb-3 flex h-12 w-12 items-center justify-center rounded-2xl bg-[#EEE9FF] text-[#6842F5]">
                      <ShieldCheck className="h-6 w-6" />
                    </div>
                    <p className="font-['Poppins'] text-lg font-semibold">
                      No {statusFilter === 'all' ? '' : statusFilter}{' '}
                      verification requests
                    </p>
                    <p className="mt-1 text-sm text-[#24143F]/65">
                      When students upload their college ID card in the app,
                      their submissions will appear here for review.
                    </p>
                  </div>
                ) : (
                  <div className="grid gap-5">
                    {filteredRows.map((row) => {
                      const imgUrl = signedUrls[row.id];
                      const isPending = row.status === 'pending';
                      const isBusy = busyId === row.id;

                      return (
                        <article
                          key={row.id}
                          className="glass-surface overflow-hidden rounded-3xl p-5 sm:p-6"
                        >
                          <div className="flex flex-col gap-5 lg:flex-row lg:items-start">
                            <div className="w-full shrink-0 lg:w-72">
                              {imgUrl ? (
                                <button
                                  type="button"
                                  onClick={() =>
                                    setPreviewModal({
                                      url: imgUrl,
                                      name: row.name,
                                      enrollment: row.enrollment_raw,
                                    })
                                  }
                                  className="group relative block w-full overflow-hidden rounded-2xl border border-[#D9D0FF] bg-[#F8F6FF]"
                                >
                                  <img
                                    src={imgUrl}
                                    alt={`${row.name} student ID`}
                                    className="h-48 w-full object-cover transition group-hover:scale-[1.02]"
                                  />
                                  <span className="absolute right-2.5 bottom-2.5 inline-flex items-center gap-1 rounded-lg bg-[#24143F]/80 px-2.5 py-1 text-xs font-medium text-white backdrop-blur-sm">
                                    <Eye className="h-3.5 w-3.5" />
                                    Zoom
                                  </span>
                                </button>
                              ) : (
                                <div className="flex h-48 items-center justify-center rounded-2xl border border-dashed border-[#D9D0FF] bg-[#F8F6FF] px-4 text-center text-xs text-[#24143F]/60">
                                  ID photo unavailable or already purged
                                </div>
                              )}
                            </div>

                            <div className="min-w-0 flex-1 space-y-3">
                              <div className="flex flex-wrap items-center gap-2">
                                <h3 className="font-['Poppins'] text-lg font-bold">
                                  {row.name}
                                </h3>
                                {row.handle && (
                                  <span className="rounded-full bg-[#EEE9FF] px-2.5 py-0.5 text-xs font-semibold text-[#6842F5]">
                                    @{row.handle}
                                  </span>
                                )}
                                <span
                                  className={`rounded-full px-2.5 py-0.5 text-xs font-semibold capitalize ${
                                    row.status === 'approved'
                                      ? 'bg-emerald-100 text-emerald-800'
                                      : row.status === 'rejected'
                                        ? 'bg-rose-100 text-rose-800'
                                        : 'bg-amber-100 text-amber-800'
                                  }`}
                                >
                                  {row.status}
                                </span>
                                {row.duplicate_suspect && (
                                  <span className="inline-flex items-center gap-1 rounded-full bg-rose-100 px-2.5 py-0.5 text-xs font-semibold text-rose-800">
                                    <AlertTriangle className="h-3.5 w-3.5" />
                                    Duplicate enrollment
                                  </span>
                                )}
                              </div>

                              <dl className="grid grid-cols-1 gap-2 text-sm sm:grid-cols-2">
                                <div>
                                  <dt className="text-xs font-medium text-[#24143F]/55">
                                    Enrollment No.
                                  </dt>
                                  <dd className="flex items-center gap-1.5 font-mono font-semibold">
                                    <span>{row.enrollment_raw}</span>
                                    <button
                                      type="button"
                                      onClick={() =>
                                        copyValue(
                                          `enroll-${row.id}`,
                                          row.enrollment_raw,
                                        )
                                      }
                                      className="inline-flex h-6 w-6 items-center justify-center rounded-md border border-[#D9D0FF]/80 bg-white/75 text-[#24143F]/65 transition hover:bg-[#EEE9FF] hover:text-[#6842F5]"
                                      title="Copy enrollment number"
                                    >
                                      {copiedKey === `enroll-${row.id}` ? (
                                        <Check className="h-3.5 w-3.5 text-emerald-600" />
                                      ) : (
                                        <Copy className="h-3.5 w-3.5" />
                                      )}
                                    </button>
                                  </dd>
                                </div>
                                <div>
                                  <dt className="text-xs font-medium text-[#24143F]/55">
                                    College
                                  </dt>
                                  <dd className="font-medium">{row.college}</dd>
                                </div>
                                <div>
                                  <dt className="text-xs font-medium text-[#24143F]/55">
                                    Email
                                  </dt>
                                  <dd className="flex items-center gap-1.5">
                                    <span className="truncate">{row.email}</span>
                                    <button
                                      type="button"
                                      onClick={() =>
                                        copyValue(`email-${row.id}`, row.email)
                                      }
                                      className="inline-flex h-6 w-6 shrink-0 items-center justify-center rounded-md border border-[#D9D0FF]/80 bg-white/75 text-[#24143F]/65 transition hover:bg-[#EEE9FF] hover:text-[#6842F5]"
                                      title="Copy email"
                                    >
                                      {copiedKey === `email-${row.id}` ? (
                                        <Check className="h-3.5 w-3.5 text-emerald-600" />
                                      ) : (
                                        <Copy className="h-3.5 w-3.5" />
                                      )}
                                    </button>
                                  </dd>
                                </div>
                                <div>
                                  <dt className="text-xs font-medium text-[#24143F]/55">
                                    Year / Branch
                                  </dt>
                                  <dd>
                                    {row.year}
                                    {row.branch ? ` • ${row.branch}` : ''}
                                  </dd>
                                </div>
                                <div>
                                  <dt className="text-xs font-medium text-[#24143F]/55">
                                    Submitted
                                  </dt>
                                  <dd>{formatDate(row.created_at)}</dd>
                                </div>
                                <div>
                                  <dt className="text-xs font-medium text-[#24143F]/55">
                                    Reviewed
                                  </dt>
                                  <dd>{formatDate(row.reviewed_at)}</dd>
                                </div>
                              </dl>

                              {row.rejection_reason && (
                                <div className="rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2 text-xs text-rose-900">
                                  <span className="font-semibold">
                                    Rejection reason:
                                  </span>{' '}
                                  {row.rejection_reason}
                                </div>
                              )}

                              {isPending && (
                                <div className="flex flex-wrap gap-3 pt-2">
                                  <button
                                    type="button"
                                    disabled={Boolean(busyId)}
                                    onClick={() => void handleApprove(row)}
                                    className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-emerald-600 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-emerald-700 disabled:opacity-50"
                                  >
                                    {isBusy ? (
                                      <Loader2 className="h-4 w-4 animate-spin" />
                                    ) : (
                                      <CheckCircle2 className="h-4 w-4" />
                                    )}
                                    Approve
                                  </button>

                                  <button
                                    type="button"
                                    disabled={Boolean(busyId)}
                                    onClick={() => {
                                      setRejectModalRow(row);
                                      setRejectReason('');
                                    }}
                                    className="inline-flex min-h-[44px] items-center gap-2 rounded-xl border border-rose-300 bg-white px-4 py-2.5 text-sm font-semibold text-rose-700 transition hover:bg-rose-50 disabled:opacity-50"
                                  >
                                    <XCircle className="h-4 w-4" />
                                    Reject
                                  </button>
                                </div>
                              )}
                            </div>
                          </div>
                        </article>
                      );
                    })}

                    {hasMore && (
                      <div className="flex justify-center pt-2">
                        <button
                          type="button"
                          disabled={loadingMore}
                          onClick={() =>
                            void loadVerifications(
                              statusFilter,
                              rows[rows.length - 1]?.created_at ?? null,
                            )
                          }
                          className="inline-flex min-h-[44px] items-center gap-2 rounded-xl border border-[#D9D0FF] bg-white px-5 py-2.5 text-sm font-semibold text-[#24143F] hover:bg-[#EEE9FF] disabled:opacity-50"
                        >
                          {loadingMore && (
                            <Loader2 className="h-4 w-4 animate-spin" />
                          )}
                          Load older requests
                        </button>
                      </div>
                    )}
                  </div>
                )}
              </>
            )}

            {activeTab === 'purge' && (
              <div className="space-y-4">
                <div className="glass-surface flex flex-wrap items-center justify-between gap-4 rounded-2xl p-5">
                  <div>
                    <h2 className="font-['Poppins'] text-base font-bold">
                      ID photos older than 30 days
                    </h2>
                    <p className="mt-0.5 text-xs text-[#24143F]/65">
                      Deletes reviewed ID card files from private storage after
                      the 30-day retention window.
                    </p>
                  </div>
                  <button
                    type="button"
                    disabled={purgingAll || purgeRows.length === 0}
                    onClick={() => void handlePurgeAll()}
                    className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-rose-600 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-rose-700 disabled:opacity-50"
                  >
                    {purgingAll ? (
                      <Loader2 className="h-4 w-4 animate-spin" />
                    ) : (
                      <Trash2 className="h-4 w-4" />
                    )}
                    Purge All ({purgeRows.length})
                  </button>
                </div>

                {loadingPurge ? (
                  <div className="glass-surface flex flex-col items-center rounded-3xl py-14">
                    <Loader2 className="h-7 w-7 animate-spin text-[#6842F5]" />
                  </div>
                ) : purgeRows.length === 0 ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm text-[#24143F]/70">
                    No expired ID photos waiting to be purged right now.
                  </div>
                ) : (
                  <div className="glass-surface divide-y divide-[#EEE9FF] overflow-hidden rounded-3xl">
                    {purgeRows.map((row) => (
                      <div
                        key={row.id}
                        className="flex flex-wrap items-center justify-between gap-4 p-4 sm:px-6"
                      >
                        <div>
                          <p className="font-semibold">{row.name}</p>
                          <p className="text-xs text-[#24143F]/60">
                            Status: {row.status} • Reviewed:{' '}
                            {formatDate(row.reviewed_at)}
                          </p>
                        </div>
                        <button
                          type="button"
                          disabled={Boolean(busyId) || purgingAll}
                          onClick={() => void handlePurgeOne(row)}
                          className="inline-flex min-h-[44px] items-center gap-1.5 rounded-xl border border-rose-300 px-3.5 py-2 text-xs font-semibold text-rose-700 hover:bg-rose-50 disabled:opacity-50"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                          Purge photo
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'users' && (
              <div className="space-y-4">
                <div className="glass-surface flex flex-col gap-3 rounded-2xl p-4 sm:flex-row sm:items-center sm:justify-between">
                  <div className="flex flex-wrap gap-2">
                    {(['all', 'verified', 'unverified', 'banned'] as const).map((f) => (
                      <button
                        key={f}
                        type="button"
                        onClick={() => setUserFilter(f)}
                        className={`min-h-[40px] rounded-xl px-3 py-1.5 text-xs font-semibold capitalize ${
                          userFilter === f ? 'bg-[#24143F] text-white' : 'bg-white/80 text-[#24143F]'
                        }`}
                      >
                        {f}
                      </button>
                    ))}
                  </div>
                  <input
                    type="text"
                    value={userSearch}
                    onChange={(e) => setUserSearch(e.target.value)}
                    placeholder="Search students, @handle, college..."
                    className="rounded-xl border border-[#D9D0FF] bg-white px-3 py-2 text-sm outline-none sm:w-72"
                  />
                </div>
                {loadingUsers ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm">Loading users...</div>
                ) : (
                  <div className="space-y-3">
                    {adminUsers.map((u) => (
                      <div key={u.id} className="glass-surface flex flex-wrap items-center justify-between gap-3 rounded-2xl p-4">
                        <div>
                          <p className="text-sm font-bold text-[#24143F]">
                            {u.name} {u.handle ? `@${u.handle}` : ''} {u.is_verified ? '✅' : '⏳'} {u.is_banned ? '🚫 BANNED' : ''}
                          </p>
                          <p className="text-xs text-[#24143F]/75">{u.email} • {u.college} • {u.year}</p>
                        </div>
                        <button
                          type="button"
                          onClick={() => void (async () => {
                            if (!supabase) return;
                            const { error } = await supabase.rpc('admin_set_user_ban', {
                              p_user_id: u.id,
                              p_banned: !u.is_banned,
                              p_reason: 'Safety moderation action',
                            });
                            if (error) setBanner({ type: 'error', text: mapAdminError(error) });
                            else await loadUsers(userSearch, userFilter);
                          })()}
                          className={`min-h-[40px] rounded-xl px-3 py-1.5 text-xs font-semibold ${
                            u.is_banned ? 'bg-emerald-600 text-white' : 'bg-rose-600 text-white'
                          }`}
                        >
                          {u.is_banned ? 'Unban' : 'Ban account'}
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'content' && (
              <div className="space-y-4">
                <div className="glass-surface rounded-2xl p-5">
                  <h2 className="font-['Poppins'] text-base font-bold">Recent Stories ({storiesMod.length})</h2>
                  <div className="mt-3 space-y-2.5">
                    {storiesMod.map((s) => (
                      <div key={s.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#D9D0FF] bg-white/80 p-3">
                        <div className="max-w-xl">
                          <p className="text-xs font-semibold text-[#6842F5]">
                            {s.author_name} • {s.audience} {s.is_hidden ? '• HIDDEN' : ''}
                          </p>
                          <p className="text-sm text-[#24143F]">{s.text}</p>
                        </div>
                        <button
                          type="button"
                          onClick={() => void (async () => {
                            if (!supabase) return;
                            const { error } = await supabase.rpc('admin_hide_story', {
                              p_story_id: s.id,
                              p_hide: !s.is_hidden,
                              p_reason: 'Hidden by moderator',
                            });
                            if (!error) await loadContentMod();
                          })()}
                          className="rounded-xl border border-[#D9D0FF] px-3 py-1.5 text-xs font-semibold"
                        >
                          {s.is_hidden ? 'Restore story' : 'Hide story'}
                        </button>
                      </div>
                    ))}
                  </div>
                </div>
                <div className="glass-surface rounded-2xl p-5">
                  <h2 className="font-['Poppins'] text-base font-bold">Recent Meetup Plans ({plansMod.length})</h2>
                  <div className="mt-3 space-y-2.5">
                    {plansMod.map((p) => (
                      <div key={p.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#D9D0FF] bg-white/80 p-3">
                        <div>
                          <p className="text-sm font-bold text-[#24143F]">{p.title} ({p.status})</p>
                          <p className="text-xs text-[#24143F]/75">{p.venue_name}, {p.area} • Host: {p.host_name}</p>
                        </div>
                        {p.status !== 'cancelled' && (
                          <button
                            type="button"
                            onClick={() => void (async () => {
                              if (!supabase) return;
                              const { error } = await supabase.rpc('admin_update_plan_status', {
                                p_plan_id: p.id,
                                p_status: 'cancelled',
                              });
                              if (!error) await loadContentMod();
                            })()}
                            className="rounded-xl bg-rose-600 px-3 py-1.5 text-xs font-semibold text-white"
                          >
                            Cancel plan
                          </button>
                        )}
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            )}

            {activeTab === 'mentors' && (
              <div className="space-y-4">
                <div className="flex gap-2">
                  {(['pending', 'all'] as const).map((f) => (
                    <button
                      key={f}
                      type="button"
                      onClick={() => setMentorFilter(f)}
                      className={`min-h-[40px] rounded-xl px-3.5 py-1.5 text-xs font-semibold capitalize ${
                        mentorFilter === f ? 'bg-[#24143F] text-white' : 'bg-white text-[#24143F]'
                      }`}
                    >
                      {f}
                    </button>
                  ))}
                </div>
                {loadingMentors ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm">Loading mentors...</div>
                ) : (
                  <div className="space-y-3">
                    {mentorsList.map((m) => (
                      <div key={m.user_id} className="glass-surface flex flex-wrap items-center justify-between gap-3 rounded-2xl p-4">
                        <div className="max-w-xl">
                          <p className="text-sm font-bold text-[#24143F]">{m.name} • {m.branch} ({m.year}) — {m.status}</p>
                          <p className="text-xs text-[#24143F]/75">{m.college} • {m.bio}</p>
                        </div>
                        {m.status === 'pending' && (
                          <div className="flex gap-2">
                            <button
                              type="button"
                              onClick={() => void (async () => {
                                if (!supabase) return;
                                await supabase.rpc('admin_review_mentor', { p_user_id: m.user_id, p_approve: true });
                                await loadMentors(mentorFilter);
                              })()}
                              className="rounded-xl bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white"
                            >
                              Approve
                            </button>
                            <button
                              type="button"
                              onClick={() => void (async () => {
                                if (!supabase) return;
                                await supabase.rpc('admin_review_mentor', { p_user_id: m.user_id, p_approve: false });
                                await loadMentors(mentorFilter);
                              })()}
                              className="rounded-xl bg-rose-600 px-3 py-1.5 text-xs font-semibold text-white"
                            >
                              Reject
                            </button>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'safety' && (
              <div className="space-y-4">
                {loadingSafety ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm">Loading safety incidents...</div>
                ) : (
                  <>
                    <div className="glass-surface rounded-2xl p-5">
                      <h2 className="font-['Poppins'] text-base font-bold">SOS Alerts ({safetyIncidents.sos_alerts.length})</h2>
                      <div className="mt-3 space-y-2.5">
                        {safetyIncidents.sos_alerts.map((a) => (
                          <div key={a.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-rose-200 bg-rose-50/70 p-3">
                            <div>
                              <p className="text-sm font-bold text-rose-900">{a.user_name} • {a.status.toUpperCase()}</p>
                              <p className="text-xs text-rose-800">{formatDate(a.triggered_at)} • {a.note || 'No note'}</p>
                            </div>
                            {a.status !== 'reviewed' && (
                              <button
                                type="button"
                                onClick={() => void (async () => {
                                  if (!supabase) return;
                                  await supabase.rpc('admin_resolve_safety_incident', {
                                    p_kind: 'sos',
                                    p_id: a.id,
                                    p_note: 'Reviewed by safety moderator',
                                  });
                                  await loadSafety();
                                })()}
                                className="rounded-xl bg-[#24143F] px-3 py-1.5 text-xs font-semibold text-white"
                              >
                                Mark reviewed
                              </button>
                            )}
                          </div>
                        ))}
                      </div>
                    </div>
                    <div className="glass-surface rounded-2xl p-5">
                      <h2 className="font-['Poppins'] text-base font-bold">Safe Walk Watches & Missed Check-ins ({safetyIncidents.safe_walks.length})</h2>
                      <div className="mt-3 space-y-2.5">
                        {safetyIncidents.safe_walks.map((w) => (
                          <div key={w.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#D9D0FF] bg-white/80 p-3">
                            <div>
                              <p className="text-sm font-bold text-[#24143F]">{w.walker_name} → {w.destination} ({w.status})</p>
                              <p className="text-xs text-[#24143F]/75">Buddy: {w.buddy_name} • ETA: {formatDate(w.expected_arrival_at)}</p>
                            </div>
                            {w.status !== 'reviewed' && (
                              <button
                                type="button"
                                onClick={() => void (async () => {
                                  if (!supabase) return;
                                  await supabase.rpc('admin_resolve_safety_incident', {
                                    p_kind: 'safe_walk',
                                    p_id: w.id,
                                    p_note: 'Reviewed by safety moderator',
                                  });
                                  await loadSafety();
                                })()}
                                className="rounded-xl border border-[#D9D0FF] px-3 py-1.5 text-xs font-semibold"
                              >
                                Mark reviewed
                              </button>
                            )}
                          </div>
                        ))}
                      </div>
                    </div>
                  </>
                )}
              </div>
            )}

            {activeTab === 'analytics' && (
              <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
                {analytics ? (
                  [
                    ['Total Students', analytics.total_users],
                    ['Verified Students', analytics.verified_users],
                    ['Pending IDs', analytics.pending_verifications],
                    ['Banned Users', analytics.banned_users],
                    ['Active 24h Stories', analytics.active_stories],
                    ['Open Meetup Plans', analytics.open_plans],
                    ['Pending Reports', analytics.pending_reports],
                    ['Pending Events', analytics.pending_event_submissions],
                    ['Pending Mentors', analytics.pending_mentors],
                    ['Active SOS / Missed Walks', analytics.active_sos_or_missed_walks],
                    ['7d Kudos Sent', analytics.kudos_7d],
                  ].map(([label, val]) => (
                    <div key={String(label)} className="glass-surface rounded-2xl p-4">
                      <p className="text-xs font-semibold text-[#24143F]/65">{label}</p>
                      <p className="mt-1 font-['Poppins'] text-2xl font-bold text-[#24143F]">{val}</p>
                    </div>
                  ))
                ) : (
                  <div className="glass-surface col-span-full rounded-3xl p-10 text-center text-sm">
                    {loadingAnalytics ? 'Loading analytics...' : 'No analytics available.'}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'moderation' && (
              <div className="space-y-6">
                <div className="glass-surface flex flex-wrap items-center justify-between gap-4 rounded-2xl p-5">
                  <div>
                    <h2 className="font-['Poppins'] text-base font-bold">
                      Story & User Reports
                    </h2>
                    <p className="mt-0.5 text-xs text-[#24143F]/65">
                      Reports do not auto-ban accounts. Dismiss false flags to
                      restore hidden stories or record moderator action.
                    </p>
                  </div>
                  <div className="inline-flex rounded-xl bg-white/70 p-1">
                    {(['pending', 'all'] as const).map((f) => (
                      <button
                        key={f}
                        type="button"
                        onClick={() => setModFilter(f)}
                        className={`rounded-lg px-3 py-1.5 text-xs font-semibold capitalize ${
                          modFilter === f
                            ? 'bg-[#6842F5] text-white'
                            : 'text-[#24143F]/75'
                        }`}
                      >
                        {f}
                      </button>
                    ))}
                  </div>
                </div>

                {loadingMod ? (
                  <div className="glass-surface flex flex-col items-center rounded-3xl py-14">
                    <Loader2 className="h-7 w-7 animate-spin text-[#6842F5]" />
                  </div>
                ) : modReports.length === 0 ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm text-[#24143F]/70">
                    No moderation reports in this filter.
                  </div>
                ) : (
                  <div className="glass-surface divide-y divide-[#EEE9FF] overflow-hidden rounded-3xl">
                    {modReports.map((rep) => (
                      <div
                        key={rep.id}
                        className="flex flex-wrap items-start justify-between gap-4 p-5"
                      >
                        <div className="max-w-2xl space-y-1.5">
                          <div className="flex flex-wrap items-center gap-2 text-xs">
                            <span className="rounded-full bg-[#EEE9FF] px-2.5 py-0.5 font-semibold uppercase text-[#6842F5]">
                              {rep.target_type}
                            </span>
                            <span className="rounded-full bg-amber-100 px-2.5 py-0.5 font-semibold text-amber-800">
                              {rep.report_count} distinct report(s)
                            </span>
                            <span className="rounded-full bg-slate-100 px-2.5 py-0.5 font-semibold text-slate-700">
                              {rep.status}
                            </span>
                            {rep.story_hidden && (
                              <span className="rounded-full bg-rose-100 px-2.5 py-0.5 font-semibold text-rose-700">
                                Temporarily hidden
                              </span>
                            )}
                          </div>
                          <p className="text-sm font-bold text-[#24143F]">
                            Target: {rep.target_name}
                            {rep.target_handle ? ` (@${rep.target_handle})` : ''}
                          </p>
                          {rep.story_text && (
                            <p className="rounded-xl bg-white/80 px-3 py-2 text-xs text-[#24143F]">
                              “{rep.story_text}”
                            </p>
                          )}
                          <p className="text-xs text-[#24143F]/75">
                            Reason: {rep.reason || 'No note provided'} • Reported
                            by {rep.reporter_name} on {formatDate(rep.created_at)}
                          </p>
                        </div>

                        {rep.status === 'pending' && (
                          <div className="flex flex-wrap gap-2">
                            <button
                              type="button"
                              disabled={busyId === rep.id}
                              onClick={() =>
                                void handleReviewModReport(rep.id, 'dismiss')
                              }
                              className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl border border-emerald-300 px-3 py-1.5 text-xs font-semibold text-emerald-700 hover:bg-emerald-50 disabled:opacity-50"
                            >
                              <Check className="h-3.5 w-3.5" />
                              Dismiss & Restore
                            </button>
                            <button
                              type="button"
                              disabled={busyId === rep.id}
                              onClick={() =>
                                void handleReviewModReport(
                                  rep.id,
                                  rep.target_type === 'story'
                                    ? 'hide_story'
                                    : 'action_taken',
                                )
                              }
                              className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl bg-rose-600 px-3 py-1.5 text-xs font-semibold text-white hover:bg-rose-700 disabled:opacity-50"
                            >
                              <XCircle className="h-3.5 w-3.5" />
                              {rep.target_type === 'story'
                                ? 'Hide Story'
                                : 'Mark Actioned'}
                            </button>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                )}

                <div className="glass-surface space-y-4 rounded-3xl p-5">
                  <div>
                    <h3 className="font-['Poppins'] text-base font-bold">
                      Banned Terms Filter ({bannedTerms.length})
                    </h3>
                    <p className="mt-0.5 text-xs text-[#24143F]/65">
                      Server-side `assert_clean_text` blocks stories, vibes, and
                      notes matching these terms.
                    </p>
                  </div>
                  <form
                    onSubmit={(e) => void handleAddBannedTerm(e)}
                    className="flex gap-2"
                  >
                    <input
                      type="text"
                      value={newBannedTerm}
                      onChange={(e) => setNewBannedTerm(e.target.value)}
                      placeholder="Add term or phrase..."
                      className="flex-1 rounded-xl border border-[#DDD4FF] bg-white px-3.5 py-2 text-sm outline-none focus:border-[#6842F5]"
                    />
                    <button
                      type="submit"
                      disabled={savingTerm || newBannedTerm.trim().length < 2}
                      className="rounded-xl bg-[#6842F5] px-4 py-2 text-sm font-semibold text-white disabled:opacity-50"
                    >
                      Add term
                    </button>
                  </form>
                  <div className="flex flex-wrap gap-2">
                    {bannedTerms.map((term) => (
                      <span
                        key={term}
                        className="inline-flex items-center gap-1.5 rounded-full bg-white px-3 py-1 text-xs font-semibold text-[#24143F]"
                      >
                        {term}
                        <button
                          type="button"
                          onClick={() => void handleRemoveBannedTerm(term)}
                          className="text-rose-600 hover:text-rose-800"
                          aria-label={`Remove ${term}`}
                        >
                          <X className="h-3.5 w-3.5" />
                        </button>
                      </span>
                    ))}
                  </div>
                </div>
              </div>
            )}

            {activeTab === 'events' && (
              <div className="space-y-6">
                <div className="glass-surface flex flex-wrap items-center justify-between gap-4 rounded-2xl p-5">
                  <div>
                    <h2 className="font-['Poppins'] text-base font-bold">
                      Live App Events ({liveEvents.length})
                    </h2>
                    <p className="mt-0.5 text-xs text-[#24143F]/65">
                      Add, edit, or remove events shown directly in the Bunkkerrs
                      app Events tab. Changes apply immediately.
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={openAddEventModal}
                    className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl bg-[#6842F5] px-4 py-2 text-xs font-semibold text-white shadow-sm transition hover:bg-[#5734DC]"
                  >
                    <Plus className="h-4 w-4" />
                    Add Event
                  </button>
                </div>

                {loadingEvents ? (
                  <div className="glass-surface flex flex-col items-center rounded-3xl py-12">
                    <Loader2 className="h-7 w-7 animate-spin text-[#6842F5]" />
                  </div>
                ) : liveEvents.length === 0 ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm text-[#24143F]/70">
                    No live events published yet. Click “Add Event” to create one.
                  </div>
                ) : (
                  <div className="glass-surface divide-y divide-[#EEE9FF] overflow-hidden rounded-3xl">
                    {liveEvents.map((ev) => (
                      <div
                        key={ev.id}
                        className="flex flex-wrap items-start justify-between gap-4 p-5"
                      >
                        <div className="max-w-2xl space-y-1">
                          <div className="flex flex-wrap items-center gap-2 text-xs">
                            <span className="rounded-full bg-[#EEE9FF] px-2.5 py-0.5 font-semibold uppercase text-[#6842F5]">
                              {ev.category}
                            </span>
                            <span className="rounded-full bg-slate-100 px-2.5 py-0.5 font-semibold text-slate-700">
                              {ev.is_online ? 'Online' : 'In-person'}
                            </span>
                            <span className="rounded-full bg-emerald-100 px-2.5 py-0.5 font-semibold text-emerald-700">
                              {ev.is_free ? 'Free' : `₹${ev.price}`}
                            </span>
                            {ev.is_girls_only && (
                              <span className="rounded-full bg-pink-100 px-2.5 py-0.5 font-semibold text-pink-700">
                                Girls only
                              </span>
                            )}
                            <span className="rounded-full bg-amber-100 px-2.5 py-0.5 font-semibold text-amber-800">
                              {ev.registered_count} going
                            </span>
                          </div>
                          <p className="text-sm font-bold text-[#24143F]">
                            {ev.title} • {ev.organizer}
                          </p>
                          <p className="inline-flex flex-wrap items-center gap-1.5 text-xs text-[#24143F]/75">
                            <Calendar className="h-3.5 w-3.5 text-[#6842F5]" />
                            {ev.venue} • {formatDate(ev.date_time)}
                          </p>
                          <p className="text-xs text-[#24143F]">
                            {ev.description}
                          </p>
                        </div>

                        <div className="flex gap-2">
                          <button
                            type="button"
                            disabled={busyId === ev.id}
                            onClick={() => openEditEventModal(ev)}
                            className="inline-flex min-h-[40px] items-center gap-1 rounded-xl border border-[#D9D0FF] bg-white px-3 py-1.5 text-xs font-semibold text-[#24143F] hover:bg-[#F8F6FF] disabled:opacity-50"
                          >
                            <Pencil className="h-3.5 w-3.5" />
                            Edit
                          </button>
                          <button
                            type="button"
                            disabled={busyId === ev.id}
                            onClick={() => void handleRemoveLiveEvent(ev)}
                            className="inline-flex min-h-[40px] items-center gap-1 rounded-xl border border-rose-300 px-3 py-1.5 text-xs font-semibold text-rose-700 hover:bg-rose-50 disabled:opacity-50"
                          >
                            {busyId === ev.id ? (
                              <Loader2 className="h-3.5 w-3.5 animate-spin" />
                            ) : (
                              <Trash2 className="h-3.5 w-3.5" />
                            )}
                            Remove
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                )}

                <div className="glass-surface flex flex-wrap items-center justify-between gap-4 rounded-2xl p-5">
                  <div>
                    <h2 className="font-['Poppins'] text-base font-bold">
                      Organizer Event Submissions
                    </h2>
                    <p className="mt-0.5 text-xs text-[#24143F]/65">
                      Events submitted by students/organizers require admin
                      approval before appearing live.
                    </p>
                  </div>
                  <div className="inline-flex rounded-xl bg-white/70 p-1">
                    {(['pending', 'all'] as const).map((f) => (
                      <button
                        key={f}
                        type="button"
                        onClick={() => setEventFilter(f)}
                        className={`rounded-lg px-3 py-1.5 text-xs font-semibold capitalize ${
                          eventFilter === f
                            ? 'bg-[#6842F5] text-white'
                            : 'text-[#24143F]/75'
                        }`}
                      >
                        {f}
                      </button>
                    ))}
                  </div>
                </div>

                {loadingEvents ? (
                  <div className="glass-surface flex flex-col items-center rounded-3xl py-14">
                    <Loader2 className="h-7 w-7 animate-spin text-[#6842F5]" />
                  </div>
                ) : eventSubs.length === 0 ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm text-[#24143F]/70">
                    No event submissions in this filter.
                  </div>
                ) : (
                  <div className="glass-surface divide-y divide-[#EEE9FF] overflow-hidden rounded-3xl">
                    {eventSubs.map((ev) => (
                      <div
                        key={ev.id}
                        className="flex flex-wrap items-start justify-between gap-4 p-5"
                      >
                        <div className="max-w-2xl space-y-1">
                          <div className="flex flex-wrap items-center gap-2 text-xs">
                            <span className="rounded-full bg-[#EEE9FF] px-2.5 py-0.5 font-semibold uppercase text-[#6842F5]">
                              {ev.category}
                            </span>
                            <span className="rounded-full bg-slate-100 px-2.5 py-0.5 font-semibold text-slate-700">
                              {ev.status}
                            </span>
                            <span className="rounded-full bg-emerald-100 px-2.5 py-0.5 font-semibold text-emerald-700">
                              {ev.is_free ? 'Free' : `₹${ev.price}`}
                            </span>
                          </div>
                          <p className="text-sm font-bold text-[#24143F]">
                            {ev.title} • {ev.organizer}
                          </p>
                          <p className="text-xs text-[#24143F]/75">
                            {ev.venue} • {formatDate(ev.date_time)} • Submitted by{' '}
                            {ev.submitter_name}
                          </p>
                          <p className="text-xs text-[#24143F]">
                            {ev.description}
                          </p>
                        </div>

                        {ev.status === 'pending' && (
                          <div className="flex gap-2">
                            <button
                              type="button"
                              disabled={busyId === ev.id}
                              onClick={() => void handleReviewEventSub(ev.id, true)}
                              className="inline-flex min-h-[40px] items-center gap-1 rounded-xl bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white hover:bg-emerald-700"
                            >
                              <Check className="h-3.5 w-3.5" />
                              Approve
                            </button>
                            <button
                              type="button"
                              disabled={busyId === ev.id}
                              onClick={() => void handleReviewEventSub(ev.id, false)}
                              className="inline-flex min-h-[40px] items-center gap-1 rounded-xl border border-rose-300 px-3 py-1.5 text-xs font-semibold text-rose-700 hover:bg-rose-50"
                            >
                              <XCircle className="h-3.5 w-3.5" />
                              Reject
                            </button>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'users' && (
              <div className="space-y-4">
                <div className="glass-surface flex flex-col gap-3 rounded-2xl p-4 sm:flex-row sm:items-center sm:justify-between">
                  <div className="flex flex-wrap gap-2">
                    {(['all', 'verified', 'unverified', 'banned'] as const).map((f) => (
                      <button
                        key={f}
                        type="button"
                        onClick={() => setUserFilter(f)}
                        className={`min-h-[40px] rounded-xl px-3 py-1.5 text-xs font-semibold capitalize ${
                          userFilter === f ? 'bg-[#24143F] text-white' : 'bg-white/80 text-[#24143F]'
                        }`}
                      >
                        {f}
                      </button>
                    ))}
                  </div>
                  <input
                    type="text"
                    value={userSearch}
                    onChange={(e) => setUserSearch(e.target.value)}
                    placeholder="Search students, @handle, college..."
                    className="rounded-xl border border-[#D9D0FF] bg-white px-3 py-2 text-sm outline-none sm:w-72"
                  />
                </div>
                {loadingUsers ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm">Loading users...</div>
                ) : (
                  <div className="space-y-3">
                    {adminUsers.map((u) => (
                      <div key={u.id} className="glass-surface flex flex-wrap items-center justify-between gap-3 rounded-2xl p-4">
                        <div>
                          <p className="text-sm font-bold text-[#24143F]">
                            {u.name} {u.handle ? `@${u.handle}` : ''} {u.is_verified ? '✅' : '⏳'} {u.is_banned ? '🚫 BANNED' : ''}
                          </p>
                          <p className="text-xs text-[#24143F]/75">{u.email} • {u.college} • {u.year}</p>
                        </div>
                        <button
                          type="button"
                          onClick={() => void (async () => {
                            if (!supabase) return;
                            const { error } = await supabase.rpc('admin_set_user_ban', {
                              p_user_id: u.id,
                              p_banned: !u.is_banned,
                              p_reason: 'Safety moderation action',
                            });
                            if (error) setBanner({ type: 'error', text: mapAdminError(error) });
                            else await loadUsers(userSearch, userFilter);
                          })()}
                          className={`min-h-[40px] rounded-xl px-3 py-1.5 text-xs font-semibold ${
                            u.is_banned ? 'bg-emerald-600 text-white' : 'bg-rose-600 text-white'
                          }`}
                        >
                          {u.is_banned ? 'Unban' : 'Ban account'}
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'content' && (
              <div className="space-y-4">
                <div className="glass-surface rounded-2xl p-5">
                  <h2 className="font-['Poppins'] text-base font-bold">Recent Stories ({storiesMod.length})</h2>
                  <div className="mt-3 space-y-2.5">
                    {storiesMod.map((s) => (
                      <div key={s.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#D9D0FF] bg-white/80 p-3">
                        <div className="max-w-xl">
                          <p className="text-xs font-semibold text-[#6842F5]">
                            {s.author_name} • {s.audience} {s.is_hidden ? '• HIDDEN' : ''}
                          </p>
                          <p className="text-sm text-[#24143F]">{s.text}</p>
                        </div>
                        <button
                          type="button"
                          onClick={() => void (async () => {
                            if (!supabase) return;
                            const { error } = await supabase.rpc('admin_hide_story', {
                              p_story_id: s.id,
                              p_hide: !s.is_hidden,
                              p_reason: 'Hidden by moderator',
                            });
                            if (!error) await loadContentMod();
                          })()}
                          className="rounded-xl border border-[#D9D0FF] px-3 py-1.5 text-xs font-semibold"
                        >
                          {s.is_hidden ? 'Restore story' : 'Hide story'}
                        </button>
                      </div>
                    ))}
                  </div>
                </div>
                <div className="glass-surface rounded-2xl p-5">
                  <h2 className="font-['Poppins'] text-base font-bold">Recent Meetup Plans ({plansMod.length})</h2>
                  <div className="mt-3 space-y-2.5">
                    {plansMod.map((p) => (
                      <div key={p.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#D9D0FF] bg-white/80 p-3">
                        <div>
                          <p className="text-sm font-bold text-[#24143F]">{p.title} ({p.status})</p>
                          <p className="text-xs text-[#24143F]/75">{p.venue_name}, {p.area} • Host: {p.host_name}</p>
                        </div>
                        {p.status !== 'cancelled' && (
                          <button
                            type="button"
                            onClick={() => void (async () => {
                              if (!supabase) return;
                              const { error } = await supabase.rpc('admin_update_plan_status', {
                                p_plan_id: p.id,
                                p_status: 'cancelled',
                              });
                              if (!error) await loadContentMod();
                            })()}
                            className="rounded-xl bg-rose-600 px-3 py-1.5 text-xs font-semibold text-white"
                          >
                            Cancel plan
                          </button>
                        )}
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            )}

            {activeTab === 'mentors' && (
              <div className="space-y-4">
                <div className="flex gap-2">
                  {(['pending', 'all'] as const).map((f) => (
                    <button
                      key={f}
                      type="button"
                      onClick={() => setMentorFilter(f)}
                      className={`min-h-[40px] rounded-xl px-3.5 py-1.5 text-xs font-semibold capitalize ${
                        mentorFilter === f ? 'bg-[#24143F] text-white' : 'bg-white text-[#24143F]'
                      }`}
                    >
                      {f}
                    </button>
                  ))}
                </div>
                {loadingMentors ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm">Loading mentors...</div>
                ) : (
                  <div className="space-y-3">
                    {mentorsList.map((m) => (
                      <div key={m.user_id} className="glass-surface flex flex-wrap items-center justify-between gap-3 rounded-2xl p-4">
                        <div className="max-w-xl">
                          <p className="text-sm font-bold text-[#24143F]">{m.name} • {m.branch} ({m.year}) — {m.status}</p>
                          <p className="text-xs text-[#24143F]/75">{m.college} • {m.bio}</p>
                        </div>
                        {m.status === 'pending' && (
                          <div className="flex gap-2">
                            <button
                              type="button"
                              onClick={() => void (async () => {
                                if (!supabase) return;
                                await supabase.rpc('admin_review_mentor', { p_user_id: m.user_id, p_approve: true });
                                await loadMentors(mentorFilter);
                              })()}
                              className="rounded-xl bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white"
                            >
                              Approve
                            </button>
                            <button
                              type="button"
                              onClick={() => void (async () => {
                                if (!supabase) return;
                                await supabase.rpc('admin_review_mentor', { p_user_id: m.user_id, p_approve: false });
                                await loadMentors(mentorFilter);
                              })()}
                              className="rounded-xl bg-rose-600 px-3 py-1.5 text-xs font-semibold text-white"
                            >
                              Reject
                            </button>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {activeTab === 'safety' && (
              <div className="space-y-4">
                {loadingSafety ? (
                  <div className="glass-surface rounded-3xl p-10 text-center text-sm">Loading safety incidents...</div>
                ) : (
                  <>
                    <div className="glass-surface rounded-2xl p-5">
                      <h2 className="font-['Poppins'] text-base font-bold">SOS Alerts ({safetyIncidents.sos_alerts.length})</h2>
                      <div className="mt-3 space-y-2.5">
                        {safetyIncidents.sos_alerts.map((a) => (
                          <div key={a.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-rose-200 bg-rose-50/70 p-3">
                            <div>
                              <p className="text-sm font-bold text-rose-900">{a.user_name} • {a.status.toUpperCase()}</p>
                              <p className="text-xs text-rose-800">{formatDate(a.triggered_at)} • {a.note || 'No note'}</p>
                            </div>
                            {a.status !== 'reviewed' && (
                              <button
                                type="button"
                                onClick={() => void (async () => {
                                  if (!supabase) return;
                                  await supabase.rpc('admin_resolve_safety_incident', {
                                    p_kind: 'sos',
                                    p_id: a.id,
                                    p_note: 'Reviewed by safety moderator',
                                  });
                                  await loadSafety();
                                })()}
                                className="rounded-xl bg-[#24143F] px-3 py-1.5 text-xs font-semibold text-white"
                              >
                                Mark reviewed
                              </button>
                            )}
                          </div>
                        ))}
                      </div>
                    </div>
                    <div className="glass-surface rounded-2xl p-5">
                      <h2 className="font-['Poppins'] text-base font-bold">Safe Walk Watches & Missed Check-ins ({safetyIncidents.safe_walks.length})</h2>
                      <div className="mt-3 space-y-2.5">
                        {safetyIncidents.safe_walks.map((w) => (
                          <div key={w.id} className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#D9D0FF] bg-white/80 p-3">
                            <div>
                              <p className="text-sm font-bold text-[#24143F]">{w.walker_name} → {w.destination} ({w.status})</p>
                              <p className="text-xs text-[#24143F]/75">Buddy: {w.buddy_name} • ETA: {formatDate(w.expected_arrival_at)}</p>
                            </div>
                            {w.status !== 'reviewed' && (
                              <button
                                type="button"
                                onClick={() => void (async () => {
                                  if (!supabase) return;
                                  await supabase.rpc('admin_resolve_safety_incident', {
                                    p_kind: 'safe_walk',
                                    p_id: w.id,
                                    p_note: 'Reviewed by safety moderator',
                                  });
                                  await loadSafety();
                                })()}
                                className="rounded-xl border border-[#D9D0FF] px-3 py-1.5 text-xs font-semibold"
                              >
                                Mark reviewed
                              </button>
                            )}
                          </div>
                        ))}
                      </div>
                    </div>
                  </>
                )}
              </div>
            )}

            {activeTab === 'analytics' && (
              <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
                {analytics ? (
                  [
                    ['Total Students', analytics.total_users],
                    ['Verified Students', analytics.verified_users],
                    ['Pending IDs', analytics.pending_verifications],
                    ['Banned Users', analytics.banned_users],
                    ['Active 24h Stories', analytics.active_stories],
                    ['Open Meetup Plans', analytics.open_plans],
                    ['Pending Reports', analytics.pending_reports],
                    ['Pending Events', analytics.pending_event_submissions],
                    ['Pending Mentors', analytics.pending_mentors],
                    ['Active SOS / Missed Walks', analytics.active_sos_or_missed_walks],
                    ['7d Kudos Sent', analytics.kudos_7d],
                  ].map(([label, val]) => (
                    <div
                      key={String(label)}
                      className="glass-surface rounded-2xl p-4 shadow-xs transition hover:-translate-y-0.5"
                    >
                      <p className="text-xs font-semibold text-[#24143F]/65">{label}</p>
                      <p className="mt-1.5 font-['Poppins'] text-2xl font-bold tabular-nums text-[#24143F]">
                        {val}
                      </p>
                    </div>
                  ))
                ) : (
                  <div className="glass-surface col-span-full rounded-3xl p-10 text-center text-sm text-[#24143F]/70">
                    {loadingAnalytics ? 'Loading analytics...' : 'No analytics available.'}
                  </div>
                )}
              </div>
            )}
            </div>
          </div>
        )}
      </main>

      {previewModal && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#180E29]/75 p-4 backdrop-blur-sm"
          onClick={() => setPreviewModal(null)}
        >
          <div
            className="glass-surface relative max-h-[90vh] w-full max-w-3xl overflow-hidden rounded-3xl p-4 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="mb-3 flex items-center justify-between gap-4 px-2">
              <div>
                <h3 className="font-['Poppins'] text-base font-bold">
                  {previewModal.name}
                </h3>
                <p className="font-mono text-xs text-[#24143F]/70">
                  Enrollment: {previewModal.enrollment}
                </p>
              </div>
              <button
                type="button"
                onClick={() => setPreviewModal(null)}
                className="rounded-xl p-2 hover:bg-[#F8F6FF]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <img
              src={previewModal.url}
              alt={previewModal.name}
              className="max-h-[75vh] w-full rounded-2xl bg-[#F8F6FF] object-contain"
            />
          </div>
        </div>
      )}

      {rejectModalRow && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#180E29]/55 p-4 backdrop-blur-sm"
          onClick={() => setRejectModalRow(null)}
        >
          <div
            className="glass-surface w-full max-w-md rounded-3xl p-6 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <h3 className="font-['Poppins'] text-lg font-bold">
                  Reject {rejectModalRow.name}
                </h3>
                <p className="mt-1 text-xs text-[#24143F]/65">
                  Student will see this reason and can resubmit their ID card.
                </p>
              </div>
              <button
                type="button"
                onClick={() => setRejectModalRow(null)}
                className="rounded-xl p-1.5 hover:bg-[#F8F6FF]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <div className="mt-4 flex flex-wrap gap-2">
              {REJECT_PRESETS.map((preset) => (
                <button
                  key={preset}
                  type="button"
                  onClick={() => setRejectReason(preset)}
                  className="rounded-xl border border-[#D9D0FF] bg-[#F8F6FF] px-3 py-1.5 text-left text-xs font-medium text-[#24143F] hover:bg-[#EEE9FF]"
                >
                  {preset}
                </button>
              ))}
            </div>

            <textarea
              rows={3}
              maxLength={200}
              value={rejectReason}
              onChange={(e) => setRejectReason(e.target.value)}
              placeholder="Write a clear reason (3–200 characters)..."
              className="mt-4 w-full rounded-2xl border border-[#D9D0FF] bg-[#F8F6FF] p-3 text-sm outline-none focus:border-[#6842F5] focus:bg-white"
            />
            <p className="mt-1 text-right text-[11px] text-[#24143F]/55">
              {rejectReason.trim().length}/200
            </p>

            <div className="mt-4 flex justify-end gap-2.5">
              <button
                type="button"
                onClick={() => setRejectModalRow(null)}
                className="min-h-[44px] rounded-xl border border-[#D9D0FF] px-4 py-2 text-sm font-semibold"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={Boolean(busyId)}
                onClick={() => void submitReject()}
                className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-rose-600 px-4 py-2 text-sm font-semibold text-white hover:bg-rose-700 disabled:opacity-50"
              >
                {busyId === rejectModalRow.id && (
                  <Loader2 className="h-4 w-4 animate-spin" />
                )}
                Confirm Reject
              </button>
            </div>
          </div>
        </div>
      )}

      {eventModalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#180E29]/55 p-4 backdrop-blur-sm"
          onClick={() => !savingEvent && setEventModalOpen(false)}
        >
          <div
            className="glass-surface max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-3xl p-6 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <h3 className="font-['Poppins'] text-lg font-bold">
                  {eventForm.id ? 'Edit Campus Event' : 'Add Campus Event'}
                </h3>
                <p className="mt-1 text-xs text-[#24143F]/65">
                  Publishes straight to the app’s Events tab for all students.
                </p>
              </div>
              <button
                type="button"
                disabled={savingEvent}
                onClick={() => setEventModalOpen(false)}
                className="rounded-xl p-1.5 hover:bg-[#F8F6FF]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <form
              onSubmit={(e) => void handleSaveEvent(e)}
              className="mt-4 space-y-3.5"
            >
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#24143F]">
                  Event Title
                </label>
                <input
                  type="text"
                  required
                  minLength={2}
                  value={eventForm.title}
                  onChange={(e) =>
                    setEventForm((f) => ({ ...f, title: e.target.value }))
                  }
                  placeholder="e.g. Flutter Zero-to-App Workshop"
                  className="w-full rounded-xl border border-[#D9D0FF] bg-white px-3.5 py-2.5 text-sm outline-none focus:border-[#6842F5]"
                />
              </div>

              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#24143F]">
                    Category
                  </label>
                  <select
                    value={eventForm.category}
                    onChange={(e) =>
                      setEventForm((f) => ({ ...f, category: e.target.value }))
                    }
                    className="w-full rounded-xl border border-[#D9D0FF] bg-white px-3.5 py-2.5 text-sm capitalize outline-none focus:border-[#6842F5]"
                  >
                    {EVENT_CATEGORIES.map((cat) => (
                      <option key={cat} value={cat} className="capitalize">
                        {cat}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#24143F]">
                    Organizer / Club
                  </label>
                  <input
                    type="text"
                    required
                    minLength={2}
                    value={eventForm.organizer}
                    onChange={(e) =>
                      setEventForm((f) => ({ ...f, organizer: e.target.value }))
                    }
                    placeholder="e.g. GDSC Campus"
                    className="w-full rounded-xl border border-[#D9D0FF] bg-white px-3.5 py-2.5 text-sm outline-none focus:border-[#6842F5]"
                  />
                </div>
              </div>

              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#24143F]">
                    Venue / Meet Link
                  </label>
                  <input
                    type="text"
                    required
                    minLength={2}
                    value={eventForm.venue}
                    onChange={(e) =>
                      setEventForm((f) => ({ ...f, venue: e.target.value }))
                    }
                    placeholder="e.g. Main Auditorium"
                    className="w-full rounded-xl border border-[#D9D0FF] bg-white px-3.5 py-2.5 text-sm outline-none focus:border-[#6842F5]"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#24143F]">
                    Date & Time
                  </label>
                  <input
                    type="datetime-local"
                    required
                    value={eventForm.date_time}
                    onChange={(e) =>
                      setEventForm((f) => ({ ...f, date_time: e.target.value }))
                    }
                    className="w-full rounded-xl border border-[#D9D0FF] bg-white px-3.5 py-2.5 text-sm outline-none focus:border-[#6842F5]"
                  />
                </div>
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-[#24143F]">
                  Description
                </label>
                <textarea
                  rows={3}
                  required
                  minLength={2}
                  value={eventForm.description}
                  onChange={(e) =>
                    setEventForm((f) => ({ ...f, description: e.target.value }))
                  }
                  placeholder="What happens in this event, perks, prerequisites..."
                  className="w-full rounded-xl border border-[#D9D0FF] bg-white p-3 text-sm outline-none focus:border-[#6842F5]"
                />
              </div>

              <div className="grid gap-3 rounded-2xl bg-white/75 p-3.5 sm:grid-cols-2">
                <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-[#24143F]">
                  <input
                    type="checkbox"
                    checked={eventForm.is_online}
                    onChange={(e) =>
                      setEventForm((f) => ({
                        ...f,
                        is_online: e.target.checked,
                      }))
                    }
                    className="h-4 w-4 accent-[#6842F5]"
                  />
                  Online Event
                </label>

                <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-[#24143F]">
                  <input
                    type="checkbox"
                    checked={eventForm.is_girls_only}
                    onChange={(e) =>
                      setEventForm((f) => ({
                        ...f,
                        is_girls_only: e.target.checked,
                      }))
                    }
                    className="h-4 w-4 accent-[#6842F5]"
                  />
                  Girls-Only Safe Event
                </label>

                <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-[#24143F]">
                  <input
                    type="checkbox"
                    checked={eventForm.is_free}
                    onChange={(e) =>
                      setEventForm((f) => ({
                        ...f,
                        is_free: e.target.checked,
                        price: e.target.checked ? '0' : f.price || '99',
                      }))
                    }
                    className="h-4 w-4 accent-[#6842F5]"
                  />
                  Free Entry
                </label>

                {!eventForm.is_free && (
                  <div className="flex items-center gap-2">
                    <span className="text-xs font-semibold text-[#24143F]">
                      Price (₹)
                    </span>
                    <input
                      type="number"
                      min={1}
                      max={99999}
                      value={eventForm.price}
                      onChange={(e) =>
                        setEventForm((f) => ({ ...f, price: e.target.value }))
                      }
                      className="w-24 rounded-lg border border-[#D9D0FF] bg-white px-2.5 py-1 text-xs outline-none focus:border-[#6842F5]"
                    />
                  </div>
                )}
              </div>

              <div className="mt-4 flex justify-end gap-2.5 pt-2">
                <button
                  type="button"
                  disabled={savingEvent}
                  onClick={() => setEventModalOpen(false)}
                  className="min-h-[44px] rounded-xl border border-[#D9D0FF] px-4 py-2 text-sm font-semibold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={savingEvent}
                  className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-[#6842F5] px-5 py-2 text-sm font-semibold text-white hover:bg-[#5734DC] disabled:opacity-50"
                >
                  {savingEvent && <Loader2 className="h-4 w-4 animate-spin" />}
                  {eventForm.id ? 'Save Changes' : 'Publish Event'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

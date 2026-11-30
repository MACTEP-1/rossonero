using Toybox.Application;
using Toybox.Application.Storage;
using Toybox.Background;
using Toybox.Lang;
using Toybox.System;
using Toybox.Time;
using Toybox.WatchUi;

// App version - shown in the on-device Customize menu's title (see
// garmin-shared-src/SettingsMenu.mc) so a stale build is obvious at a
// glance instead of only discoverable by comparing screenshots against
// source, which has bitten this project before (santorini-sunset's
// date-contrast fix looked "not applied" in a screenshot that actually
// just predated the rebuild). Bump this on every push to the device or
// the Store dashboard, using the same value in both places. Scheme:
// MAJOR.MINOR.PATCH - MAJOR only for a real public-facing milestone
// (e.g. going from Beta to full Store release), MINOR for a round that
// adds a new field/feature, PATCH for a pure bug/visual fix. 1.0.0 is
// the informal baseline (everything through the Moon Phase round);
// 1.0.1 was the step-progress-ring rendering fix; 1.1.0 is this round -
// the ring is now also shown in Analog mode (previously Digital-only),
// a real behavior change so MINOR rather than PATCH. See the project
// status doc's "Versioning introduced" section for the full scheme and
// what to type into the Store dashboard on each submission.
// 1.3.0 = optional "Follow a team" score line (TeamScoreService.mc),
// vivoactive5 dropped.
const APP_VERSION = "1.3.0";

// (:background) because Garmin also constructs the App class inside the
// 5-minute background process of the optional Follow-a-team score line
// (TeamScoreService.mc). Keep initialize()/onStart() light: they run
// there too, with very little memory.
(:background)
class RossoneroApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }
    function onStart(state as Lang.Dictionary?) as Void {
    }
    function onStop(state as Lang.Dictionary?) as Void {
    }
    function getInitialView() as [ WatchUi.Views ] or [ WatchUi.Views, WatchUi.InputDelegates ] {
        // Foreground only, so this is where the score fetch gets
        // switched on/off to match the settings.
        updateScoreSchedule();
        // WatchFaceInputDelegate (garmin-shared-src) wires up long-press-to-swap-
        // fields - see that file and RossoneroView.mc's toggleAltFields()
        // for the full explanation. Needs a live reference to the view
        // instance, so it's constructed here rather than inline in the
        // return array.
        var view = new RossoneroView();
        return [ view, new WatchFaceInputDelegate(view) ];
    }
    function onSettingsChanged() as Void {
        updateScoreSchedule();
        WatchUi.requestUpdate();
    }

    // ---- Optional "Follow a team" score line ----------------------------

    // Fetch every 5 minutes (the shortest Garmin allows) only while the
    // feature is on with a team and key set; otherwise no background
    // wake-ups at all, so users who never turn it on pay nothing for it.
    function updateScoreSchedule() as Void {
        if (!(Toybox has :Background)) {
            return;
        }
        if (TeamScore.enabled()) {
            Background.registerForTemporalEvent(new Time.Duration(5 * 60));
        } else {
            Background.deleteTemporalEvent();
        }
    }

    function getServiceDelegate() as [ System.ServiceDelegate ] {
        return [ new TeamScoreService() ];
    }

    // Only a successful fetch (has an "m" list) replaces the stored
    // result; errors are ignored so a dropped phone connection doesn't
    // blank out the last known score.
    function onBackgroundData(data as Application.PersistableType) as Void {
        if (data instanceof Lang.Dictionary && (data as Lang.Dictionary)["m"] != null) {
            Storage.setValue("teamScore", data as Lang.Dictionary);
            System.println("TeamScore: saved on the watch face side");
            WatchUi.requestUpdate();
        } else {
            System.println("TeamScore: background reported an error or the feature is off");
        }
    }
    // On-device "Customize" settings (hold the button in watch-face
    // selection mode) - see garmin-shared-src/SettingsMenu.mc for the full
    // explanation. SettingsMenu/SettingsDelegate now come from that
    // shared file (via monkey.jungle's sourcePath), not a per-project
    // class - class names dropped their "Rossonero" prefix accordingly.
    // Only applies to watch faces/data fields, which this is.
    function getSettingsView() as [ WatchUi.Views ] or [ WatchUi.Views, WatchUi.InputDelegates ] or Null {
        return [ new SettingsMenu(), new SettingsDelegate() ];
    }
}
function getApp() as RossoneroApp {
    return Application.getApp() as RossoneroApp;
}

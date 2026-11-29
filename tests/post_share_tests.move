// Copyright (c) Miso Labs, Inc.
// SPDX-License-Identifier: Apache-2.0

#[test_only]
module miso_music::post_share_tests;

use miso_music::{
    composition::{Self, Composition, CompositionAdminCap},
    recording::{Self, Recording, RecordingAdminCap},
    release::{Self, Release, ReleaseAdminCap, ReleaseCreatedEvent},
    test_helpers
};
use std::unit_test::{assert_eq, destroy};
use sui::{dynamic_field, event, test_scenario};

const OWNER: address = @0xA1;
const STRANGER: address = @0x51;

fun share_composition(scenario: &mut test_scenario::Scenario): (CompositionAdminCap, ID) {
    let (composition, cap) = composition::new(scenario.ctx());
    let composition_id = object::id(&composition);
    composition.share();
    (cap, composition_id)
}

fun share_recording(scenario: &mut test_scenario::Scenario): (RecordingAdminCap, ID) {
    let ctx = scenario.ctx();
    let composition_id = test_helpers::fake_id(ctx);
    let (recording, cap) = recording::new_for_testing(composition_id, ctx);
    let recording_id = object::id(&recording);
    recording.share();
    (cap, recording_id)
}

fun share_release(scenario: &mut test_scenario::Scenario): (ReleaseAdminCap, ID) {
    let ctx = scenario.ctx();
    let recording_id = test_helpers::fake_id(ctx);
    let (release, cap) = release::new(
        vector[release::new_release_track_for_testing(recording_id)],
        ctx,
    );
    let release_id = object::id(&release);
    release.share();
    let mut events = event::events_by_type<ReleaseCreatedEvent>();
    assert_eq!(events.length(), 1);
    let (
        event_release_id,
        event_release_admin_cap_id,
        event_recording_ids,
    ) = release::release_created_fields_for_testing(&events.pop_back());
    assert_eq!(event_release_id, release_id);
    assert_eq!(event_release_admin_cap_id, object::id(&cap));
    assert_eq!(event_recording_ids, vector[recording_id]);
    (cap, release_id)
}

// === Composition ===

#[test]
fun composition_uid_mut_works_after_share() {
    let mut scenario = test_scenario::begin(OWNER);
    let (cap, _composition_id) = share_composition(&mut scenario);
    scenario.next_tx(OWNER);
    let mut composition = scenario.take_shared<Composition>();
    dynamic_field::add(composition.uid_mut(&cap), b"extension", 42u64);
    assert!(dynamic_field::exists(composition.uid(), b"extension"));
    assert_eq!(*dynamic_field::borrow<vector<u8>, u64>(composition.uid(), b"extension"), 42);
    test_scenario::return_shared(composition);
    destroy(cap);
    scenario.end();
}

#[test, expected_failure(abort_code = composition::EUnauthorized)]
fun composition_uid_mut_wrong_cap_aborts() {
    let mut scenario = test_scenario::begin(OWNER);
    let (owner_cap, owner_composition_id) = share_composition(&mut scenario);
    scenario.next_tx(STRANGER);
    let (stranger_cap, _stranger_composition_id) = share_composition(&mut scenario);
    scenario.next_tx(STRANGER);
    let mut owner_composition = test_scenario::take_shared_by_id<Composition>(
        &scenario,
        owner_composition_id,
    );
    let _uid = owner_composition.uid_mut(&stranger_cap);
    test_scenario::return_shared(owner_composition);
    destroy(owner_cap);
    destroy(stranger_cap);
    abort
}

// === Recording ===

#[test]
fun recording_uid_mut_works_after_share() {
    let mut scenario = test_scenario::begin(OWNER);
    let (cap, _recording_id) = share_recording(&mut scenario);
    scenario.next_tx(OWNER);
    let mut recording = scenario.take_shared<Recording>();
    dynamic_field::add(recording.uid_mut(&cap), b"master", 7u64);
    assert!(dynamic_field::exists(recording.uid(), b"master"));
    test_scenario::return_shared(recording);
    destroy(cap);
    scenario.end();
}

#[test, expected_failure(abort_code = recording::EUnauthorized)]
fun recording_uid_mut_wrong_cap_aborts() {
    let mut scenario = test_scenario::begin(OWNER);
    let (owner_cap, owner_recording_id) = share_recording(&mut scenario);
    scenario.next_tx(STRANGER);
    let (stranger_cap, _stranger_recording_id) = share_recording(&mut scenario);
    scenario.next_tx(STRANGER);
    let mut owner_recording = test_scenario::take_shared_by_id<Recording>(
        &scenario,
        owner_recording_id,
    );
    let _uid = owner_recording.uid_mut(&stranger_cap);
    test_scenario::return_shared(owner_recording);
    destroy(owner_cap);
    destroy(stranger_cap);
    abort
}

// === Release ===

#[test]
fun release_share_twice_emits_nothing() {
    let mut scenario = test_scenario::begin(OWNER);
    let (cap, release_id) = share_release(&mut scenario);
    scenario.next_tx(OWNER);
    let release = scenario.take_shared<Release>();
    release.share();
    assert_eq!(event::events_by_type<ReleaseCreatedEvent>().length(), 0);
    assert_eq!(release_id, cap.release_id());
    destroy(cap);
    scenario.end();
}

#[test]
fun release_uid_mut_works_after_share() {
    let mut scenario = test_scenario::begin(OWNER);
    let (cap, _release_id) = share_release(&mut scenario);
    scenario.next_tx(OWNER);
    let mut release = scenario.take_shared<Release>();
    dynamic_field::add(release.uid_mut(&cap), b"metadata", 9u64);
    assert!(dynamic_field::exists(release.uid(), b"metadata"));
    test_scenario::return_shared(release);
    destroy(cap);
    scenario.end();
}

#[test]
fun shared_release_keeps_track_order() {
    let mut scenario = test_scenario::begin(OWNER);
    let ctx = scenario.ctx();
    let recording_ids = vector::tabulate!(3, |_| test_helpers::fake_id(ctx));
    let (release, cap) = release::new_for_testing(recording_ids, ctx);
    release.share();
    scenario.next_tx(STRANGER);
    let release = scenario.take_shared<Release>();
    assert_eq!(*release.recording_ids(), recording_ids);
    test_scenario::return_shared(release);
    destroy(cap);
    scenario.end();
}

#[test]
fun release_dynamic_field_attached_before_share_survives() {
    let mut scenario = test_scenario::begin(OWNER);
    let ctx = scenario.ctx();
    let (mut release, cap) = release::new_for_testing(vector[test_helpers::fake_id(ctx)], ctx);
    dynamic_field::add(release.uid_mut(&cap), b"cover", 5u64);
    release.share();
    scenario.next_tx(STRANGER);
    let release = scenario.take_shared<Release>();
    assert_eq!(*dynamic_field::borrow<vector<u8>, u64>(release.uid(), b"cover"), 5);
    test_scenario::return_shared(release);
    destroy(cap);
    scenario.end();
}

#[test, expected_failure(abort_code = release::EUnauthorized)]
fun release_uid_mut_wrong_cap_aborts() {
    let mut scenario = test_scenario::begin(OWNER);
    let (owner_cap, owner_release_id) = share_release(&mut scenario);
    scenario.next_tx(STRANGER);
    let (stranger_cap, _stranger_release_id) = share_release(&mut scenario);
    scenario.next_tx(STRANGER);
    let mut owner_release = test_scenario::take_shared_by_id<Release>(&scenario, owner_release_id);
    let _uid = owner_release.uid_mut(&stranger_cap);
    test_scenario::return_shared(owner_release);
    destroy(owner_cap);
    destroy(stranger_cap);
    abort
}

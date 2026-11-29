// Copyright (c) Miso Labs, Inc.
// SPDX-License-Identifier: Apache-2.0

#[test_only]
module miso_music::recording_tests;

use miso_music::{composition, recording::{Self, Recording, RecordingCreatedEvent}};
use std::unit_test::{assert_eq, destroy};
use sui::{event, test_scenario};

const OWNER: address = @0xA1;

// === Lifecycle ===

#[test]
fun new_returns_recording_and_derived_cap() {
    let ctx = &mut tx_context::dummy();
    let (composition, composition_cap) = composition::new(ctx);
    let composition_id = object::id(&composition);
    let (recording, cap) = recording::new(&composition, ctx);
    let recording_id = object::id(&recording);
    let cap_id = object::id(&cap);
    assert_eq!(recording.composition_id(), composition_id);
    assert_eq!(cap.recording_id(), recording_id);
    assert_eq!(recording.uid().to_inner(), recording_id);
    assert_eq!(object::id_address(&cap), recording::derive_cap_address_for_testing(recording_id));
    let mut events = event::events_by_type<RecordingCreatedEvent>();
    assert_eq!(events.length(), 1);
    let (
        ev_recording_id,
        ev_cap_id,
        ev_composition_id,
    ) = recording::recording_created_fields_for_testing(&events.pop_back());
    assert_eq!(ev_recording_id, recording_id);
    assert_eq!(ev_cap_id, cap_id);
    assert_eq!(ev_composition_id, composition_id);
    destroy(recording);
    destroy(cap);
    destroy(composition);
    destroy(composition_cap);
}

#[test]
fun shares_the_recording() {
    let mut scenario = test_scenario::begin(OWNER);
    let (composition, composition_cap) = composition::new(scenario.ctx());
    let (recording, cap) = recording::new(&composition, scenario.ctx());
    recording.share();
    scenario.next_tx(OWNER);
    let recording = scenario.take_shared<Recording>();
    assert_eq!(cap.recording_id(), object::id(&recording));
    test_scenario::return_shared(recording);
    destroy(cap);
    destroy(composition);
    destroy(composition_cap);
    scenario.end();
}

// === Authorization ===

#[test]
fun uid_mut_accepts_the_recording_cap_before_share() {
    let ctx = &mut tx_context::dummy();
    let (composition, composition_cap) = composition::new(ctx);
    let (mut recording, cap) = recording::new(&composition, ctx);
    recording.uid_mut(&cap);
    destroy(recording);
    destroy(cap);
    destroy(composition);
    destroy(composition_cap);
}

#[test, expected_failure(abort_code = recording::EUnauthorized)]
fun uid_mut_rejects_another_recording_cap_before_share() {
    let ctx = &mut tx_context::dummy();
    let (composition, composition_cap) = composition::new(ctx);
    let (mut recording, cap) = recording::new(&composition, ctx);
    let (other_recording, other_cap) = recording::new(&composition, ctx);
    recording.uid_mut(&other_cap);
    destroy(recording);
    destroy(cap);
    destroy(other_recording);
    destroy(other_cap);
    destroy(composition);
    destroy(composition_cap);
}

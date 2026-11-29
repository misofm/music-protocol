// Copyright (c) Miso Labs, Inc.
// SPDX-License-Identifier: Apache-2.0

#[test_only]
module miso_music::composition_tests;

use miso_music::composition::{Self, Composition, CompositionCreatedEvent};
use std::unit_test::{assert_eq, destroy};
use sui::{event, test_scenario};

const OWNER: address = @0xA1;

// === Lifecycle ===

#[test]
fun new_returns_composition_and_derived_cap() {
    let ctx = &mut tx_context::dummy();
    let (composition, cap) = composition::new(ctx);
    let composition_id = object::id(&composition);
    let cap_id = object::id(&cap);
    assert_eq!(cap.composition_id(), composition_id);
    assert_eq!(composition.uid().to_inner(), composition_id);
    assert_eq!(
        object::id_address(&cap),
        composition::derive_cap_address_for_testing(composition_id),
    );
    let mut events = event::events_by_type<CompositionCreatedEvent>();
    assert_eq!(events.length(), 1);
    let (ev_composition_id, ev_cap_id) = composition::composition_created_fields_for_testing(
        &events.pop_back(),
    );
    assert_eq!(ev_composition_id, composition_id);
    assert_eq!(ev_cap_id, cap_id);
    destroy(composition);
    destroy(cap);
}

#[test]
fun two_compositions_have_distinct_ids() {
    let ctx = &mut tx_context::dummy();
    let (a, cap_a) = composition::new(ctx);
    let (b, cap_b) = composition::new(ctx);
    assert!(object::id(&a) != object::id(&b));
    assert!(object::id(&cap_a) != object::id(&cap_b));
    destroy(a);
    destroy(cap_a);
    destroy(b);
    destroy(cap_b);
}

#[test]
fun shares_the_composition() {
    let mut scenario = test_scenario::begin(OWNER);
    let (composition, cap) = composition::new(scenario.ctx());
    composition.share();
    scenario.next_tx(OWNER);
    let composition = scenario.take_shared<Composition>();
    assert_eq!(cap.composition_id(), object::id(&composition));
    test_scenario::return_shared(composition);
    destroy(cap);
    scenario.end();
}

// === Authorization ===

#[test]
fun uid_mut_accepts_the_composition_cap_before_share() {
    let ctx = &mut tx_context::dummy();
    let (mut composition, cap) = composition::new(ctx);
    composition.uid_mut(&cap);
    destroy(composition);
    destroy(cap);
}

#[test, expected_failure(abort_code = composition::EUnauthorized)]
fun uid_mut_rejects_another_composition_cap_before_share() {
    let ctx = &mut tx_context::dummy();
    let (mut composition, cap) = composition::new(ctx);
    let (other_composition, other_cap) = composition::new(ctx);
    composition.uid_mut(&other_cap);
    destroy(composition);
    destroy(cap);
    destroy(other_composition);
    destroy(other_cap);
}

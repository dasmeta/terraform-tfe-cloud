package dasmeta.tagging_test

import data.dasmeta.tagging
import rego.v1

tags := {"Customer": "example-customer", "Environment": "dev", "ManageLevel": "environment", "Owner": "CloudTeam", "ManagedBy": "Terraform"}

resource(kind, values) := {"address": sprintf("module.main.%s.example", [kind]), "mode": "managed", "type": kind, "change": {"actions": ["create"], "after": values}}

run(name, resources) := {"run": {"organization": {"name": "example-org"}, "workspace": {"name": name}}, "plan": {"resource_changes": resources}}

denials(resources) := result if result := tagging.deny with input as run("1-environments_dev_vpc", resources)

evaluate(i) := result if result := tagging.deny with input as i

has_rule(result, rule) if {
	some message in result
	contains(message, rule)
}

test_good_dev if denials([resource("aws_vpc", {"tags_all": tags})]) == []
test_good_prod if tagging.deny == [] with input as run("1-environments_prod_vpc", [resource("aws_vpc", {"tags_all": object.union(tags, {"Environment": "prod"})})])
test_good_account if tagging.deny == [] with input as run("0-accounts_dev_account", [resource("aws_vpc", {"tags": object.union(tags, {"ManageLevel": "account"})})])
test_wrong_customer if has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {"Customer": "wrong"})})]), "Customer")
test_env_alias_rejected if has_rule(denials([resource("aws_vpc", {"tags": object.union(object.remove(tags, ["Environment"]), {"Env": "dev"})})]), "Environment")
test_wrong_permitted_environment if has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {"Environment": "prod"})})]), "Environment")
test_wrong_permitted_managelevel if has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {"ManageLevel": "account"})})]), "ManageLevel")
test_missing_each_required_tag if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] { has_rule(denials([resource("aws_vpc", {"tags": object.remove(tags, [key])})]), key) }
test_empty_each_required_tag if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] { has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {key: ""})})]), key) }
test_unknown_each_required_tag if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] { r := resource("aws_vpc", {"tags_all": tags}); changed := object.union(r.change, {"after_unknown": {"tags_all": {key: true}}}); has_rule(denials([object.union(r, {"change": changed})]), key)}

test_unknown_tags_all_cannot_fallback if {
	r := resource("aws_vpc", {"tags": tags})
	changed := object.union(r.change, {"after_unknown": {"tags_all": true}})
	has_rule(denials([object.union(r, {"change": changed})]), "UNKNOWN")
}

test_tags_all_takes_precedence if has_rule(denials([resource("aws_vpc", {"tags_all": {}, "tags": tags})]), "Customer")
test_mixed_services_five_tags if tagging.deny == [] with input as run("1-environments_dev_eks", [resource("aws_eks_cluster", {"tags": tags}), resource("aws_kms_key", {"tags": tags}), resource("aws_cloudwatch_log_group", {"tags": tags})])
test_services_without_optional_apn if every kind in ["aws_vpc", "aws_acm_certificate", "aws_cloudwatch_log_group", "aws_backup_vault", "aws_bedrockagent_agent", "aws_iam_role", "aws_cloudwatch_metric_alarm", "aws_cloudwatch_event_rule"] { denials([resource(kind, {"tags": tags})]) == [] }
test_unknown_type_with_tags if denials([resource("aws_future_service", {"tags": tags})]) == []
test_optional_apn_any_value if every value in ["", "any-value", "pc:unregistered", ["arbitrary"], null] { denials([resource("aws_vpc", {"tags": object.union(tags, {"aws-apn-id": value})})]) == [] }

test_optional_apn_unknown_map_value if {
	r := resource("aws_vpc", {"tags_all": object.union(tags, {"aws-apn-id": null})})
	changed := object.union(r.change, {"after_unknown": {"tags_all": {"aws-apn-id": true}}})
	denials([object.union(r, {"change": changed})]) == []
}

test_unknown_type_without_tags if has_rule(denials([resource("aws_future_service", {})]), "TAG_SCHEMA_COVERAGE_GAP")
test_known_taggable_without_tags if has_rule(denials([resource("aws_vpc", {})]), "Customer")

test_noop_checked if {
	r := resource("aws_vpc", {"tags": {}})
	has_rule(denials([object.union(r, {"change": object.union(r.change, {"actions": ["no-op"]})})]), "Customer")
}

test_replacement_checked if {
	r := resource("aws_vpc", {"tags": {}})
	has_rule(denials([object.union(r, {"change": object.union(r.change, {"actions": ["delete", "create"]})})]), "Customer")
}

test_nested_planned_fallback if {
	i := run("1-environments_dev_vpc", [])
	p := {"planned_values": {"root_module": {"child_modules": [{"address": "module.a", "child_modules": [{"resources": [{"address": "module.a.module.b.aws_vpc.bad", "mode": "managed", "type": "aws_vpc", "values": {"tags": {}}}]}]}]}}}
	has_rule(evaluate(object.union(object.remove(i, ["plan"]), {"plan": p})), "Customer")
}

test_empty_changes_does_not_hide_planned if {
	i := run("1-environments_dev_vpc", [])
	p := object.union(i.plan, {"planned_values": {"root_module": {"resources": [{"address": "aws_vpc.bad", "mode": "managed", "type": "aws_vpc", "values": {"tags": {}}}]}}})
	has_rule(evaluate(object.union(object.remove(i, ["plan"]), {"plan": p})), "Customer")
}

test_delete_data_nonaws_ignored if {
	r := resource("aws_vpc", {})
	denials([object.union(r, {"change": {"actions": ["delete"], "after": null}}), object.union(resource("aws_ami", {}), {"mode": "data"}), resource("helm_release", {})]) == []
}

test_delete_overrides_planned if {
	r := resource("aws_vpc", {})
	i := run("1-environments_dev_vpc", [object.union(r, {"change": {"actions": ["delete"], "after": null}})])
	p := object.union(i.plan, {"planned_values": {"root_module": {"resources": [{"address": r.address, "mode": "managed", "type": "aws_vpc", "values": {"tags": {}}}]}}})
	tagging.deny == [] with input as object.union(object.remove(i, ["plan"]), {"plan": p})
}

product_environments := {
	"2-products_example_dev_app": "dev",
	"2-products_example_prod_app": "prod",
	"2-products_example_prod_name_dev_app": "dev",
	"2-products_example_int_app": "int",
	"2-products_example_stage_app": "stage",
	"2-products_example_pre-prod_app": "pre-prod",
}

product_config := object.union(tagging.configuration, {"product_environments": product_environments})

product_tags := object.union(tags, {"ManageLevel": "product"})

product_denials(name, values) := result if {
	result := tagging.deny with input as run(name, [resource("aws_vpc", {"tags_all": values})]) with data.dasmeta.tagging.configuration as product_config
}

test_product_good_dev if product_denials("2-products_example_dev_app", product_tags) == []
test_product_good_prod if product_denials("2-products_example_prod_app", object.union(product_tags, {"Environment": "prod"})) == []
test_product_name_with_underscores_uses_source_environment if product_denials("2-products_example_prod_name_dev_app", product_tags) == []
test_product_wrong_manage_level if has_rule(product_denials("2-products_example_dev_app", tags), "ManageLevel")
test_product_wrong_environment if has_rule(product_denials("2-products_example_dev_app", object.union(product_tags, {"Environment": "prod"})), "Environment")
test_product_optional_apn if product_denials("2-products_example_dev_app", object.union(product_tags, {"aws-apn-id": "arbitrary"})) == []
test_product_missing_tags if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] { has_rule(product_denials("2-products_example_dev_app", object.remove(product_tags, [key])), key) }
test_product_int_default if product_denials("2-products_example_int_app", object.union(product_tags, {"Environment": "int"})) == []

test_product_int_narrowed_configuration_gap if {
	configuration := object.union(product_config, {"environments": ["dev", "prod"]})
	result := tagging.deny with input as run("2-products_example_int_app", []) with tagging.configuration as configuration
	has_rule(result, "ENVIRONMENT_CONFIGURATION_GAP")
}

test_product_configured_int if {
	configuration := object.union(product_config, {"environments": ["dev", "prod", "int"]})
	tagging.deny == [] with input as run("2-products_example_int_app", [resource("aws_vpc", {"tags_all": object.union(product_tags, {"Environment": "int"})})]) with data.dasmeta.tagging.configuration as configuration
}

test_product_missing_context_fails_closed if has_rule(evaluate(run("2-products_unknown_dev_app", [resource("aws_vpc", {"tags": product_tags})])), "PRODUCT_CONTEXT_CONFIGURATION_GAP")
test_infrastructure_excluded if tagging.deny == [] with input as run("infrastructure", [resource("aws_vpc", {"tags": {}})])
test_missing_metadata_fails if count(evaluate({"plan": {"resource_changes": []}})) > 0

test_wrong_org_fails if {
	i := run("1-environments_dev_vpc", [])
	count(evaluate(object.union(i, {"run": object.union(i.run, {"organization": {"name": "other"}})}))) > 0
}

test_malformed_metadata_fails if count(evaluate({"run": {"organization": {"name": "example-org"}, "workspace": {"name": 42}}, "plan": {"resource_changes": []}})) > 0

test_missing_plan_fails if {
	i := run("1-environments_dev_vpc", [])
	count(evaluate(object.remove(i, ["plan"]))) > 0
}

test_malformed_plan_fails if every p in [null, {}, {"resource_changes": {}}, {"planned_values": {"root_module": {"resources": "bad"}}}] { i := run("1-environments_dev_vpc", []); count(evaluate(object.union(object.remove(i, ["plan"]), {"plan": p}))) > 0}
test_malformed_resource_fails if count(denials([{"type": "aws_vpc"}])) > 0
test_empty_legitimate_plan if denials([]) == []
test_int_default_environment if evaluate(run("1-environments_int_vpc", [resource("aws_vpc", {"tags": object.union(tags, {"Environment": "int"})})])) == []

test_int_narrowed_configuration_gap if {
	config := object.union(tagging.configuration, {"environments": ["dev", "prod"]})
	result := tagging.deny with input as run("1-environments_int_vpc", []) with tagging.configuration as config
	has_rule(result, "ENVIRONMENT_CONFIGURATION_GAP")
}

test_unexpected_scoped_name if count(evaluate(run("1-environments_dev", []))) > 0
test_untaggable_configuration_ignored if every kind in ["aws_route", "aws_iam_role_policy_attachment", "aws_route53_record", "aws_s3_bucket_policy", "aws_kms_alias"] { denials([resource(kind, {})]) == [] }

test_confirmed_untaggable_iam_and_scheduler if every kind in ["aws_iam_access_key", "aws_iam_account_password_policy", "aws_scheduler_schedule"] {
	denials([resource(kind, {})]) == []
}

test_identitystore_group_tagging_classification if {
	denials([resource("aws_identitystore_group", {})]) == []
	has_rule(denials([resource("aws_identitystore_group", {"tags_all": {}})]), "Customer")
}

# AWS provider 5.x exposes no independent tags on these configuration resources.
security_hub_tagless_types := {
	"aws_securityhub_account", "aws_securityhub_action_target",
	"aws_securityhub_finding_aggregator", "aws_securityhub_standards_subscription",
	"aws_config_configuration_recorder", "aws_config_configuration_recorder_status",
	"aws_config_delivery_channel", "aws_inspector2_enabler",
}

security_hub_taggable_types := {
	"aws_cloudwatch_event_rule", "aws_cloudwatch_metric_alarm", "aws_cloudwatch_log_group",
	"aws_dynamodb_table", "aws_sqs_queue", "aws_ssm_parameter", "aws_s3_bucket",
	"aws_iam_policy", "aws_iam_role", "aws_iam_service_linked_role",
	"aws_lambda_function", "aws_sns_topic",
}

security_hub_resources(tag_values) := array.concat(
	[resource(kind, {}) | some kind in security_hub_tagless_types],
	[resource(kind, {"tags_all": tag_values}) | some kind in security_hub_taggable_types],
)

test_security_hub_tagless_resources_excluded_without_tag_evidence if every kind in security_hub_tagless_types {
	i := run("0-accounts_dev_security-hub", [resource(kind, {})])
	result := tagging.decision with input as i
	result.deny == []
	result.checked_aws_resources == 0
	result.excluded_resources == 1
}

test_security_hub_tagless_resources_with_tag_maps_require_all_tags if every kind in security_hub_tagless_types {
	every source in ["tags", "tags_all"] {
		result := denials([resource(kind, {source: {}})])
		count(result) == 5
		every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
			has_rule(result, sprintf("%s expected", [key]))
		}
	}
}

test_security_hub_tagless_resources_with_unknown_tag_evidence_fail_closed if every kind in security_hub_tagless_types {
	every source in ["tags", "tags_all"] {
		r := resource(kind, {})
		changed := object.union(r.change, {"after_unknown": {source: true}})
		result := denials([object.union(r, {"change": changed})])
		has_rule(result, "TAG_SCHEMA_COVERAGE_GAP")
	}
}

test_security_hub_tagless_resources_with_malformed_tag_maps_fail_closed if every kind in security_hub_tagless_types {
	result := denials([resource(kind, {"tags_all": null})])
	has_rule(result, "TAG_SCHEMA_INVALID")
	has_rule(result, "TAG_SCHEMA_COVERAGE_GAP")
}

test_security_hub_supported_resources_still_require_all_tags if every kind in security_hub_taggable_types {
	result := denials([resource(kind, {"tags_all": {}})])
	count(result) == 5
	every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
		has_rule(result, sprintf("%s expected", [key]))
	}
}

test_security_hub_mixed_account_plan_with_complete_tags_passes if {
	account_tags := object.union(tags, {"ManageLevel": "account"})
	i := run("0-accounts_dev_security-hub", security_hub_resources(account_tags))
	result := tagging.decision with input as i
	result.deny == []
	result.checked_aws_resources == 12
	result.excluded_resources == 8
	result.coverage_gaps == []
}

test_security_hub_mixed_account_plan_rejects_legacy_account_env_tags if {
	legacy_tags := object.union(object.remove(tags, ["Customer", "Environment"]), {"Account": "example-customer", "Env": "dev", "ManageLevel": "account"})
	i := run("0-accounts_dev_security-hub", security_hub_resources(legacy_tags))
	result := tagging.decision with input as i
	count(result.deny) == 24
	result.checked_aws_resources == 12
	result.excluded_resources == 8
	result.coverage_gaps == []
	every kind in security_hub_taggable_types {
		every key in ["Customer", "Environment"] {
			has_rule(result.deny, sprintf("module.main.%s.example: %s expected", [kind, key]))
		}
	}
}

test_sso_permission_sets_still_require_tags if {
	denials([resource("aws_ssoadmin_permission_set", {"tags_all": tags})]) == []
	result := denials([resource("aws_ssoadmin_permission_set", {"tags_all": {}})])
	every key in ["Customer", "ManageLevel", "Environment", "Owner", "ManagedBy"] {
		has_rule(result, sprintf("%s expected", [key]))
	}
}

test_scheduler_ecs_task_tags_do_not_tag_schedule if {
	denials([resource("aws_scheduler_schedule", {"target": [{"ecs_parameters": [{"tags": {"Service": "task-only"}}]}]})]) == []
}

test_taggable_iam_resources_still_require_tags if every kind in ["aws_iam_user", "aws_iam_role", "aws_iam_policy"] {
	result := denials([resource(kind, {})])
	every key in ["Customer", "ManageLevel", "Environment", "Owner", "ManagedBy"] {
		has_rule(result, sprintf("%s expected", [key]))
	}
	denials([resource(kind, {"tags_all": tags})]) == []
}

test_asg_tags if {
	list := [{"key": key, "value": value, "propagate_at_launch": true} | some key, value in tags]
	denials([resource("aws_autoscaling_group", {"tag": list})]) == []
}

test_asg_propagation_required if {
	list := [{"key": key, "value": value, "propagate_at_launch": false} | some key, value in tags]
	has_rule(denials([resource("aws_autoscaling_group", {"tag": list})]), "propagate_at_launch")
}

test_ec2_tag_required_write_checked if has_rule(denials([resource("aws_ec2_tag", {"key": "Customer", "value": "wrong", "resource_id": "i-example"})]), "Customer")
test_ec2_tag_coverage_gap if has_rule(denials([resource("aws_ec2_tag", {"key": "Customer", "value": "example-customer", "resource_id": "i-example"})]), "TARGET_TAG_COVERAGE_GAP")

test_ec2_required_tag_removal if {
	r := resource("aws_ec2_tag", {})
	changed := {"actions": ["delete"], "before": {"key": "Environment", "value": "dev"}, "after": null}
	has_rule(denials([object.union(r, {"change": changed})]), "REQUIRED_TAG_REMOVAL")
}

test_multi_resource_eks_vpc if {
	result := denials([resource("aws_eks_cluster", {"tags": tags}), resource("aws_vpc", {"tags": object.union(tags, {"Customer": "wrong"})})])
	count(result) == 1
	contains(result[0], "aws_vpc")
	contains(result[0], "Customer")
}

test_deterministic_array if {
	result := denials([resource("aws_vpc", {"tags": {}}), resource("aws_vpc", {"tags": {}})])
	is_array(result)
	result == sort({message | some message in result})
}

test_invalid_unknown_tag_metadata if {
	r := resource("aws_vpc", {"tags_all": tags})
	changed := object.union(r.change, {"after_unknown": {"tags_all": {"Customer": "invalid"}}})
	count(denials([object.union(r, {"change": changed})])) > 0
}

test_resource_attributes_are_not_module_structure if {
	i := run("1-environments_dev_vpc", [])
	p := {"planned_values": {"root_module": {"resources": [{"address": "aws_vpc.good", "mode": "managed", "type": "aws_vpc", "values": {"tags": tags, "resources": "ordinary attribute", "child_modules": "ordinary attribute"}}]}}}
	evaluate(object.union(object.remove(i, ["plan"]), {"plan": p})) == []
}

test_additional_tagless_types if every kind in ["aws_cloudwatch_log_stream", "aws_backup_selection", "aws_lambda_layer_version"] { denials([resource(kind, {})]) == [] }

test_partial_changes_union if {
	i := run("1-environments_dev_vpc", [resource("aws_eks_cluster", {"tags": tags})])
	p := object.union(i.plan, {"planned_values": {"root_module": {"resources": [{"address": "aws_vpc.other", "mode": "managed", "type": "aws_vpc", "values": {"tags": {}}}]}}})
	has_rule(evaluate(object.union(object.remove(i, ["plan"]), {"plan": p})), "aws_vpc.other")
}

test_changed_after_overrides_stale_planned if {
	r := resource("aws_vpc", {"tags": tags})
	i := run("1-environments_dev_vpc", [r])
	p := object.union(i.plan, {"planned_values": {"root_module": {"resources": [{"address": r.address, "mode": "managed", "type": "aws_vpc", "values": {"tags": {}}}]}}})
	evaluate(object.union(object.remove(i, ["plan"]), {"plan": p})) == []
}

test_vpc_default_resources_mapping if {
	every kind in ["aws_default_network_acl", "aws_default_route_table", "aws_default_security_group", "aws_egress_only_internet_gateway"] {
		denials([resource(kind, {"tags_all": tags})]) == []
	}
}

test_resource_classifications_disjoint if {
	count(tagging.untaggable & tagging.known_taggable) == 0
}

test_tagless_classification_does_not_ignore_tag_map if {
	has_rule(denials([resource("aws_iam_role_policy_attachment", {"tags_all": {}})]), "Customer")
}

test_excluded_resource_shapes_do_not_fail_policy if {
	denials([
		{"address": "data.aws_ami.latest", "type": "aws_ami", "mode": "data", "change": {"actions": ["read"], "after": null, "after_unknown": true}},
		{"address": "helm_release.example", "type": "helm_release", "mode": "managed", "change": {"actions": ["create"], "after": null, "after_unknown": true}},
	]) == []
}

test_asg_duplicate_keys_return_diagnostic if {
	list := array.concat([{"key": key, "value": value, "propagate_at_launch": true} | some key, value in tags], [{"key": "Customer", "value": "wrong", "propagate_at_launch": true}])
	result := denials([resource("aws_autoscaling_group", {"tag": list})])
	is_array(result)
	has_rule(result, "ASG_TAGS_INVALID")
}

test_ec2_optional_apn_write_only_target_coverage if {
	result := denials([resource("aws_ec2_tag", {"key": "aws-apn-id", "value": "arbitrary", "resource_id": "i-example"})])
	count(result) == 1
	has_rule(result, "TARGET_TAG_COVERAGE_GAP")
	not has_rule(result, "APN")
	not has_rule(result, "aws-apn-id expected")
}

test_ec2_optional_apn_removal_passes if {
	r := resource("aws_ec2_tag", {})
	changed := {"actions": ["delete"], "before": {"key": "aws-apn-id", "value": "arbitrary"}, "after": null}
	denials([object.union(r, {"change": changed})]) == []
}

test_asg_optional_apn_propagation_not_required if {
	list := array.concat([{"key": key, "value": value, "propagate_at_launch": true} | some key, value in tags], [{"key": "aws-apn-id", "value": "arbitrary", "propagate_at_launch": false}])
	denials([resource("aws_autoscaling_group", {"tag": list})]) == []
}

test_asg_shape_only_unknown_masks_pass if {
	list := [{"key": key, "value": value, "propagate_at_launch": true} | some key, value in tags]
	every mask in [[{}, {}, {}, {}], [{"key": false, "value": false, "propagate_at_launch": false}, {}, {}, {}], false] {
		r := resource("aws_autoscaling_group", {"tag": list})
		changed := object.union(r.change, {"after_unknown": {"tag": mask}})
		denials([object.union(r, {"change": changed})]) == []
	}
}

test_asg_true_unknown_mask_reports_coverage if {
	list := [{"key": key, "value": value, "propagate_at_launch": true} | some key, value in tags]
	r := resource("aws_autoscaling_group", {"tag": list})
	changed := object.union(r.change, {"after_unknown": {"tag": [{"value": true}, {}, {}, {}]}})
	result := denials([object.union(r, {"change": changed})])
	has_rule(result, "ASG_UNKNOWN_COVERAGE_GAP")
	not has_rule(result, "Customer expected")
}

test_asg_malformed_unknown_mask_rejected if {
	list := [{"key": key, "value": value, "propagate_at_launch": true} | some key, value in tags]
	every mask in [null, "bad", 1, [{"value": null}], [{"value": "bad"}], [{"value": 1}]] {
		r := resource("aws_autoscaling_group", {"tag": list})
		changed := object.union(r.change, {"after_unknown": {"tag": mask}})
		has_rule(denials([object.union(r, {"change": changed})]), "ASG_UNKNOWN_MASK_INVALID")
	}
}

test_empty_resource_type_is_invalid if {
	has_rule(denials([resource("", {})]), "RESOURCE_INVALID")
}

test_another_organization_and_customer if {
	config := object.union(tagging.configuration, {"organization": "another-org", "customer": "another-customer"})
	i := run("1-environments_dev_vpc", [resource("aws_vpc", {"tags": object.union(tags, {"Customer": "another-customer"})})])
	changed := object.union(i, {"run": object.union(i.run, {"organization": {"name": "another-org"}})})
	tagging.deny == [] with input as changed with tagging.configuration as config
}

test_configurable_environment if {
	config := object.union(tagging.configuration, {"environments": ["stage-2"]})
	i := run("1-environments_stage-2_vpc", [resource("aws_vpc", {"tags": object.union(tags, {"Environment": "stage-2"})})])
	tagging.deny == [] with input as i with tagging.configuration as config
}

test_unapproved_arbitrary_environment_is_configuration_gap if {
	result := tagging.deny with input as run("1-environments_preview_vpc", [])
	has_rule(result, "ENVIRONMENT_CONFIGURATION_GAP")
	not has_rule(result, "WORKSPACE_NAMING_INVALID")
}

test_configured_int_environment if {
	config := object.union(tagging.configuration, {"environments": ["int"]})
	i := run("1-environments_int_vpc", [resource("aws_vpc", {"tags": object.union(tags, {"Environment": "int"})})])
	tagging.deny == [] with input as i with tagging.configuration as config
}

# Approved value dictionaries apply to scalar tag values, including adapters.
test_all_approved_owner_teams if every owner in ["CloudTeam", "InfrastructureTeam", "DasMetaTeam"] {
	denials([resource("aws_vpc", {"tags": object.union(tags, {"Owner": owner})})]) == []
}

test_invalid_owner_values if every owner in ["cloudteam", "OtherTeam", "DevOpsTeam", ["CloudTeam", "InfrastructureTeam", "DasMetaTeam"]] {
	has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {"Owner": owner})})]), "Owner")
}

test_invalid_managedby_values if every value in ["terraform", "OtherTool", ["Terraform"]] {
	has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {"ManagedBy": value})})]), "ManagedBy")
}

test_legacy_account_not_customer_alias if {
	has_rule(denials([resource("aws_vpc", {"tags": object.union(object.remove(tags, ["Customer"]), {"Account": "example-customer"})})]), "Customer")
}

test_additional_account_allowed if denials([resource("aws_vpc", {"tags": object.union(tags, {"Account": "legacy-value"})})]) == []
test_all_six_default_environments if every env in ["dev", "stage", "int", "prod", "pre-prod", "root"] {
	evaluate(run(sprintf("1-environments_%s_vpc", [env]), [resource("aws_vpc", {"tags": object.union(tags, {"Environment": env})})])) == []
}

test_root_account_environment if evaluate(run("0-accounts_root_account", [resource("aws_vpc", {"tags": object.union(tags, {"Environment": "root", "ManageLevel": "account"})})])) == []
test_product_stage_preprod if every env in ["stage", "pre-prod"] {
	product_denials(sprintf("2-products_example_%s_app", [env]), object.union(product_tags, {"Environment": env})) == []
}

test_asg_each_required_propagation if every required in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
	list := [{"key": key, "value": value, "propagate_at_launch": key != required} | some key, value in tags]
	has_rule(denials([resource("aws_autoscaling_group", {"tag": list})]), "ASG_TAGS_INVALID")
}

test_asg_all_owner_teams if every owner in ["CloudTeam", "InfrastructureTeam", "DasMetaTeam"] {
	values := object.union(tags, {"Owner": owner})
	list := [{"key": key, "value": value, "propagate_at_launch": true} | some key, value in values]
	denials([resource("aws_autoscaling_group", {"tag": list})]) == []
}

test_ec2_all_required_tag_writes if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
	has_rule(denials([resource("aws_ec2_tag", {"key": key, "value": "wrong"})]), sprintf("%s expected", [key]))
}

test_ec2_valid_owner_membership if every owner in ["CloudTeam", "InfrastructureTeam", "DasMetaTeam"] {
	result := denials([resource("aws_ec2_tag", {"key": "Owner", "value": owner})])
	count(result) == 1
	has_rule(result, "TARGET_TAG_COVERAGE_GAP")
}

test_ec2_invalid_owner_and_managedby_values if every pair in [["Owner", "DevOpsTeam"], ["Owner", "cloudteam"], ["Owner", ["CloudTeam"]], ["ManagedBy", "terraform"], ["ManagedBy", ["Terraform"]]] {
	has_rule(denials([resource("aws_ec2_tag", {"key": pair[0], "value": pair[1]})]), sprintf("%s expected", [pair[0]]))
}

test_ec2_all_required_write_unknowns if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
	r := resource("aws_ec2_tag", {"key": key, "value": tags[key]})
	every field in ["key", "value"] {
		changed := object.union(r.change, {"after_unknown": {field: true}})
		has_rule(denials([object.union(r, {"change": changed})]), sprintf("%s expected", [key]))
	}
}

test_ec2_all_required_removals if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
	r := resource("aws_ec2_tag", {})
	changed := {"actions": ["delete"], "before": {"key": key}, "after": null}
	has_rule(denials([object.union(r, {"change": changed})]), sprintf("REQUIRED_TAG_REMOVAL expected required %s", [key]))
}

test_each_required_value_rejects_array if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
	has_rule(denials([resource("aws_vpc", {"tags": object.union(tags, {key: [tags[key]]})})]), key)
}

test_ec2_each_required_valid_write if every key in ["Customer", "Environment", "ManageLevel", "Owner", "ManagedBy"] {
	result := denials([resource("aws_ec2_tag", {"key": key, "value": tags[key]})])
	count(result) == 1
	has_rule(result, "TARGET_TAG_COVERAGE_GAP")
}

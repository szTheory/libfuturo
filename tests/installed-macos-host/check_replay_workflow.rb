#!/usr/bin/env ruby
# SPDX-License-Identifier: MIT
require "yaml"

EXPECTED_REPLAY =
  'LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --replay "$report_root/replay.json"'
EXPECTED_BUILD =
  'LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --build'
EXPECTED_VERIFY =
  'python3 -B tests/installed-macos-host/replay_evidence.py verify "$report_root/replay.json" --expect-app-checkpoints 3 --require-fixed-consumer'
EXPECTED_REPEAT =
  "./scripts/check-macos-player.sh --tests '^host_dmg_audio$' --repeat 100"
EXPECTED_ACTION = "actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9"
EXPECTED_CHECKER = "/usr/bin/ruby tests/installed-macos-host/check_replay_workflow.rb .github/workflows/native.yml"
EXPECTED_OUTPUT = 'echo "diagnostics_dir=$diagnostics_dir" >> "$GITHUB_OUTPUT"'
EXPECTED_DIAGNOSTICS = 'diagnostics_dir="$report_root/replay.diagnostics"'
EXPECTED_ARTIFACT_PATH = '${{ steps.phase14_replay.outputs.diagnostics_dir }}'

def steps_for(workflow, job_name = "native")
  workflow.fetch("jobs").fetch(job_name).fetch("steps")
end

def replay_step(workflow)
  steps_for(workflow).find { |step| step["id"] == "phase14_replay" }
end

def upload_step(workflow)
  steps_for(workflow).find do |step|
    step.fetch("with", {}).fetch("name", nil) == "macos-player-replay-diagnostics"
  end
end

def build_step(workflow)
  steps_for(workflow).find do |step|
    step.fetch("run", "").strip == EXPECTED_BUILD
  end
end

def repeat_step(workflow)
  steps_for(workflow).find do |step|
    step.fetch("run", "").strip == EXPECTED_REPEAT
  end
end

def contract_errors(native, linux = nil)
  errors = []
  steps = steps_for(native)
  errors << "native job timeout must remain 50 minutes" unless
    native.fetch("jobs").fetch("native").fetch("timeout-minutes", nil) == 50
  replay = replay_step(native)
  upload = upload_step(native)
  unless replay
    return ["native workflow is missing the phase14_replay step"]
  end

  run = replay.fetch("run", "")
  replay_index = steps.index(replay)
  package_index = steps.index { |step| step.fetch("name", "").include?("Build and verify the macOS player package") }
  pal_index = steps.index { |step| step.fetch("name", "").include?("Qualify the PAL host product") }
  preflight = steps.find { |step| step.fetch("name", "") == "Preflight PAL checks" }
  preflight_index = steps.index(preflight) if preflight
  errors << "native preflight must run this workflow contract before package work" unless
    preflight && preflight.fetch("run", "").include?(EXPECTED_CHECKER) &&
    package_index && preflight_index && preflight_index < package_index
  build = build_step(native)
  build_index = steps.index(build) if build
  errors << "native workflow must build the experimental NES replay host before replay" unless
    build && package_index && build_index &&
    package_index < build_index && build_index < replay_index
  repeat = repeat_step(native)
  repeat_index = steps.index(repeat) if repeat
  errors << "native workflow must repeat host_dmg_audio 100 times after the package step and before the experimental build" unless
    repeat && package_index && build_index && repeat_index &&
    package_index < repeat_index && repeat_index < build_index
  errors << "replay step must follow package checks and precede PAL qualification" unless
    package_index && pal_index && package_index < replay_index && replay_index < pal_index
  errors << "replay step must use a private report_root under RUNNER_TEMP" unless
    run.include?('report_root=$(mktemp -d "${RUNNER_TEMP:-/tmp}/libfuturo-replay.XXXXXX")') &&
    run.include?('chmod 700 "$report_root"')
  output_index = run.index(EXPECTED_OUTPUT)
  replay_command_index = run.index(EXPECTED_REPLAY)
  verify_command_index = run.index(EXPECTED_VERIFY)
  errors << "replay step must publish the exact diagnostics directory before replay" unless
    run.include?(EXPECTED_DIAGNOSTICS) && run.include?(EXPECTED_OUTPUT) &&
    run.index(EXPECTED_DIAGNOSTICS) && output_index && replay_command_index &&
    run.index(EXPECTED_DIAGNOSTICS) < output_index &&
    output_index < replay_command_index
  errors << "replay step must invoke the canonical generated --replay command" unless
    run.include?(EXPECTED_REPLAY)
  errors << "replay step must verify the report with three app checkpoints" unless
    run.include?(EXPECTED_VERIFY) && replay_command_index && verify_command_index &&
    verify_command_index > replay_command_index

  unless upload
    errors << "native workflow is missing the pinned artifact upload step"
    return errors
  end
  upload_index = steps.index(upload)
  errors << "diagnostics upload must follow the replay step" unless upload_index > replay_index
  condition = upload.fetch("if", "").gsub(/\s+/, " ").strip
  errors << "upload condition must require workflow and replay-step failure" unless
    condition == "${{ failure() && steps.phase14_replay.outcome == 'failure' }}"
  errors << "upload path must use the replay step's exact diagnostics output" unless
    upload.fetch("with", {}).fetch("path", nil) == EXPECTED_ARTIFACT_PATH
  errors << "artifact upload must retain the approved full action SHA" unless
    upload.fetch("uses", nil) == EXPECTED_ACTION
  if linux
    linux_steps = linux.fetch("jobs").values.flat_map { |job| job.fetch("steps", []) }
    linux_pins = linux_steps.map { |step| step["uses"] }.compact
      .select { |value| value.start_with?("actions/upload-artifact@") }
    errors << "artifact upload must share the existing Linux action pin" unless
      linux_pins.include?(EXPECTED_ACTION)
  end
  upload_options = upload.fetch("with", {})
  errors << "upload must fail when the expected diagnostics bundle is missing" unless
    upload_options.fetch("if-no-files-found", nil) == "error"
  errors << "diagnostics artifact retention must be three days" unless
    upload_options.fetch("retention-days", nil) == 3
  errors
end

def assert_rejected(label, native, linux)
  errors = contract_errors(native, linux)
  raise "negative control accepted altered #{label} contract" if errors.empty?
end

def run_negative_controls(native, linux)
  mutation = lambda do |label, &block|
    changed_native = Marshal.load(Marshal.dump(native))
    changed_linux = Marshal.load(Marshal.dump(linux))
    block.call(changed_native, changed_linux)
    assert_rejected(label, changed_native, changed_linux)
  end
  mutation.call("removed DMG audio repeat step") do |candidate, _|
    steps_for(candidate).delete(repeat_step(candidate))
  end
  mutation.call("weakened DMG audio repeat count") do |candidate, _|
    repeat_step(candidate)["run"] = repeat_step(candidate)["run"].sub("--repeat 100", "--repeat 1")
  end
  mutation.call("replay command") do |candidate, _|
    replay_step(candidate)["run"] = replay_step(candidate)["run"].sub("--replay", "--replay-broken")
  end
  mutation.call("report verifier") do |candidate, _|
    replay_step(candidate)["run"] = replay_step(candidate)["run"].sub("--expect-app-checkpoints 3", "--expect-app-checkpoints 2")
  end
  mutation.call("verifier order") do |candidate, _|
    step = replay_step(candidate)
    lines = step["run"].lines
    replay_index = lines.index { |line| line.include?(EXPECTED_REPLAY) }
    verify_index = lines.index { |line| line.include?(EXPECTED_VERIFY) }
    lines[replay_index], lines[verify_index] = lines[verify_index], lines[replay_index]
    step["run"] = lines.join
  end
  mutation.call("late output publication") do |candidate, _|
    step = replay_step(candidate)
    step["run"] = step["run"].sub("#{EXPECTED_OUTPUT}\n", "") + "\n#{EXPECTED_OUTPUT}\n"
  end
  mutation.call("diagnostics output path") do |candidate, _|
    replay_step(candidate)["run"] = replay_step(candidate)["run"].sub("replay.diagnostics", "other.diagnostics")
  end
  mutation.call("artifact output path") do |candidate, _|
    upload_step(candidate).fetch("with")["path"] = "${{ runner.temp }}/replay.diagnostics"
  end
  mutation.call("replay failure condition") do |candidate, _|
    upload_step(candidate)["if"] = "${{ failure() }}"
  end
  mutation.call("OR-combined failure condition") do |candidate, _|
    upload_step(candidate)["if"] = "${{ failure() || steps.phase14_replay.outcome == 'failure' }}"
  end
  mutation.call("workflow failure condition") do |candidate, _|
    upload_step(candidate)["if"] = "${{ steps.phase14_replay.outcome == 'failure' }}"
  end
  mutation.call("artifact action pin") do |candidate, _|
    upload_step(candidate)["uses"] = upload_step(candidate)["uses"].sub(/@[0-9a-f]{40}/, "@#v7")
  end
  mutation.call("missing-file policy") do |candidate, _|
    upload_step(candidate).fetch("with")["if-no-files-found"] = "warn"
  end
  mutation.call("artifact retention") do |candidate, _|
    upload_step(candidate).fetch("with")["retention-days"] = 14
  end
  mutation.call("missing experimental replay-host build") do |candidate, _|
    steps_for(candidate).reject! do |step|
      step.fetch("run", "").strip == EXPECTED_BUILD
    end
  end
  mutation.call("non-experimental replay-host build") do |candidate, _|
    build = build_step(candidate)
    build["run"] = "./scripts/check-macos-player.sh --build"
  end
  mutation.call("missing recurring contract gate") do |candidate, _|
    preflight = steps_for(candidate).find { |step| step.fetch("name", "") == "Preflight PAL checks" }
    preflight["run"] = preflight.fetch("run", "").sub(EXPECTED_CHECKER, "")
  end
end

def main
  unless (1..2).cover?(ARGV.length)
    warn "usage: /usr/bin/ruby tests/installed-macos-host/check_replay_workflow.rb NATIVE_WORKFLOW [LINUX_WORKFLOW]"
    return 2
  end
  begin
    native = YAML.safe_load(File.read(ARGV[0]), aliases: false)
    linux = YAML.safe_load(File.read(ARGV[1]), aliases: false) if ARGV[1]
    errors = contract_errors(native, linux)
    unless errors.empty?
      errors.each { |error| warn "replay workflow contract: #{error}" }
      return 1
    end
    run_negative_controls(native, linux)
    puts "replay_workflow_contract: status=pass negative_controls=17"
    0
  rescue Psych::Exception, KeyError, TypeError, NoMethodError, RuntimeError => error
    warn "replay workflow contract: invalid workflow structure (#{error.class}: #{error.message})"
    1
  end
end

exit(main)

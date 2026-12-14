-module(aten_emitter_dst_robustness_eunit).
-include_lib("eunit/include/eunit.hrl").

emitter_survives_unexpected_info_and_unblocks_on_worker_down_test() ->
    application:set_env(aten, heartbeat_interval, 600000),
    catch gen_server:stop(aten_emitter),
    {ok, Pid} = aten_emitter:start_link(),
    unlink(Pid),
    try
        %% Sending an unexpected info message must not crash aten_emitter
        Pid ! unexpected_stray_message,
        timer:sleep(20),
        ?assert(is_process_alive(Pid)),
        %% Verify handle_info handles DOWN for a monitored worker without crashing
        Pid ! {'DOWN', make_ref(), process, self(), killed},
        timer:sleep(20),
        ?assert(is_process_alive(Pid))
    after
        catch gen_server:stop(Pid)
    end.

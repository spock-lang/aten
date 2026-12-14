-module(aten_detector_dst_watcher_leak_eunit).
-include_lib("eunit/include/eunit.hrl").

unregister_and_down_prune_empty_watcher_maps_test() ->
    application:set_env(aten, poll_interval, 600000),
    catch gen_server:stop(aten_detector),
    {ok, Det} = aten_detector:start_link(),
    try
        aten_detector:register(temp1@dst),
        aten_detector:unregister(temp1@dst),
        P = spawn(fun() -> aten_detector:register(temp2@dst), receive stop -> ok end end),
        timer:sleep(20),
        exit(P, kill),
        timer:sleep(20),
        {state, _Tref, _Int, _Th, _NS, Watchers} = sys:get_state(Det),
        ?assertEqual(#{}, Watchers)
    after
        catch gen_server:stop(Det)
    end.

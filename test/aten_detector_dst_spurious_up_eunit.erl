-module(aten_detector_dst_spurious_up_eunit).
-include_lib("eunit/include/eunit.hrl").

high_prob_new_node_must_not_emit_up_test() ->
    application:set_env(aten, poll_interval, 600000),
    application:set_env(aten, detection_threshold, 0.99),
    catch gen_server:stop(aten_detector),
    catch gen_server:stop(aten_sink),
    {ok, Sink} = aten_sink:start_link(),
    {ok, Det} = aten_detector:start_link(),
    try
        Node = dead_peer@dst,
        aten_detector:register(Node),
        %% Initial registration for unknown node emits down
        receive {node_event, Node, down} -> ok after 500 -> ?assert(false) end,
        %% Inject a node into aten_sink that already has failure probability 1.0 (>= 0.99)
        S0 = aten_detect:init(1.5),
        S1 = aten_detect:sample_now(S0),
        S2 = aten_detect:sample_now(S1),
        {state, F, Samples, Next, Max, Fac} = S2,
        Stale = {state, F - 10000000, Samples, Next, Max, Fac},
        sys:replace_state(Sink, fun({state, Data0, Mons, Factor}) ->
            {state, Data0#{Node => Stale}, Mons, Factor}
        end),
        ?assertEqual(1.0, maps:get(Node, aten_sink:get_failure_probabilities())),
        %% Trigger poll: node has probability 1.0 >= 0.99, must NOT emit spurious up!
        Det ! poll,
        _ = sys:get_state(Det),
        receive
            {node_event, Node, up} -> ?assert(false)
        after 100 ->
            ok
        end
    after
        catch gen_server:stop(Det),
        catch gen_server:stop(Sink)
    end.

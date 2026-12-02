import DeviceMockeyLib

/// The definitions that the fixture documents hold, built in code as their tests in Mockey Redux build them.
enum Sample {
    /// The definitions of `full.json`: every kind of definition and every setting.
    static func full() throws -> Definitions {
        try full(customers: customers(), defaultPlanID: plan().id)
    }

    /// The definitions of `full.json` with their default plan, `Gold path`, applied: the service `Customers`
    /// is in static mode and has the delay of the plan, and everything else is as the document states it.
    static func fullWithDefaultPlanApplied() throws -> Definitions {
        try full(customers: customers(responseMode: .static, delayMillis: 250), defaultPlanID: plan().id)
    }

    /// The definitions of `full.json` without the designation of a default plan, or with another one.
    static func full(designating defaultPlanID: PlanID?) throws -> Definitions {
        try full(customers: customers(), defaultPlanID: defaultPlanID)
    }

    private static func full(customers: Service, defaultPlanID: PlanID?) throws -> Definitions {
        let orders = try Service(id: .named("svc-orders"), name: "Orders", mockURL: "http://api.example.com/orders")
        let twist = try twist()
        return try Definitions(
            services: [customers, orders],
            plans: [plan()],
            twists: [twist],
            settings: Settings(
                enabledTwistID: twist.id,
                outboundProxy: OutboundProxy(url: "http://proxy.example.com:3128", isEnabled: true),
                universalErrorScenario: ScenarioReference(serviceID: customers.id, scenarioID: .named("scn-error")),
                defaultPlanID: defaultPlanID
            )
        )
    }

    /// The definitions of `small.json`: one service, one plan, and an outbound proxy.
    static func small() throws -> Definitions {
        let fine = try Scenario(id: .named("scn-ok"), name: "ok", responseBody: "fine")
        let orders = try Service(
            id: .named("svc-orders"),
            name: "Orders",
            mockURL: "orders",
            scenarios: [fine],
            defaultScenarioID: fine.id
        )
        let plan = try Plan(
            id: .named("plan-static"),
            name: "All static",
            items: [PlanItem(serviceName: "Orders", scenarioName: "ok", responseMode: .static)]
        )
        let proxy = OutboundProxy(url: "http://proxy.example.com:3128", isEnabled: true)
        return Definitions(services: [orders], plans: [plan], settings: Settings(outboundProxy: proxy))
    }

    /// The scenario of `full.json` that has no attribute at its default value.
    static func gold() throws -> Scenario {
        try Scenario(
            id: .named("scn-gold"),
            name: "gold customer",
            responseBody: #"{"tier":"gold"}"#,
            statusCode: 201,
            headers: [
                Header(name: "Set-Cookie", value: "a=1"),
                Header(name: "Content-Type", value: "application/json"),
                Header(name: "Set-Cookie", value: "b=2")
            ],
            matchCriterion: .text(.holding("ABC123")),
            methodRestriction: "POST",
            delayMillis: 500,
            tags: Tags(["smoke regression"])
        )
    }

    /// The service of `full.json` that has no attribute at its default value. The document states the dynamic
    /// mode and a delay of 100 ms for it, and its default plan gives it another mode and another delay.
    static func customers(responseMode: ResponseMode = .dynamic, delayMillis: Int = 100) throws -> Service {
        let gold = try gold()
        let ruled = try Scenario(
            id: .named("scn-rules"),
            name: "by rules",
            matchCriterion: .rules(source: #"{"url":[]}"#)
        )
        let failure = try Scenario(id: .named("scn-error"), name: "error")
        return try Service(
            id: .named("svc-customers"),
            name: "Customers",
            mockURL: "customer/{id}",
            description: "Customer directory",
            realURLs: ["http://qa1.example.com/customers/{id}", "http://qa2.example.com/customers/{id}"],
            defaultRealURLIndex: 1,
            responseMode: responseMode,
            delayMillis: delayMillis,
            tags: Tags(["crm"]),
            scenarios: [gold, ruled, failure],
            defaultScenarioID: gold.id,
            errorScenarioID: failure.id,
            requestRules: #"{"headers":[]}"#,
            requestRulesEnabled: true,
            inspectorName: "session-check",
            responseSchema: #"{"type":"object"}"#,
            responseSchemaEnabled: true
        )
    }

    /// The plan of `full.json`.
    static func plan() throws -> Plan {
        try Plan(
            id: .named("plan-gold"),
            name: "Gold path",
            description: "Everything gold",
            tags: Tags(["demo"]),
            items: [
                PlanItem(
                    serviceName: "Customers",
                    scenarioName: "gold customer",
                    responseMode: .static,
                    delayMillis: 250
                ),
                PlanItem(serviceName: "Orders")
            ]
        )
    }

    /// The twist configuration of `full.json`.
    static func twist() throws -> TwistConfiguration {
        try TwistConfiguration(
            id: .named("twist-qa2"),
            name: "to-qa2",
            pairs: [
                TwistPair(origination: "qa1", destination: "qa2"),
                TwistPair(origination: "example.com", destination: "example.org")
            ]
        )
    }
}

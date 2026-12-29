-- Arms the fixture from a playtest: workspace:SetAttribute("QAFixture", stage) on the Server.
workspace:GetAttributeChangedSignal("QAFixture"):Connect(function()
	require(script.Parent.Fixture)(workspace:GetAttribute("QAFixture"), workspace:GetAttribute("QAWeapon"), nil, workspace:GetAttribute("QATank"))
end)

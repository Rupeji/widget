--!strict

function render()
	return ui.box({
		padding = 16,
		radius = 12,
		background = "surfaceContainer",
		children = {
			ui.text({
				text = "Xbox Tester funcionando",
				size = 16,
				color = "primary",
			}),
		},
	})
end

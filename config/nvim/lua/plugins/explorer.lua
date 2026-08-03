return {
	{
		"folke/snacks.nvim",
		opts = {
			picker = {
				sources = {
					explorer = {
						hidden = true, -- Includes dotfiles like .env in search results
						ignored = true, -- Includes git-ignored files in search results
					},
				},
			},
		},
	},
}

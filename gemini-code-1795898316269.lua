loadstring(game:HttpGet("https://pastefy.app/z8hrUL3O/raw",true))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local ativo = false
local parandoTudo = false

local ehMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

local META_MINERIOS = 4
local META_MIN = 1
local META_MAX = 30
local LIMITE_FOME_SEDE = 30
local META_SACIEDADE_COMPLETA = 100

local COOLDOWN_COMPRA = 0.45
local COOLDOWN_EQUIPAR = 0.35
local COOLDOWN_CONSUMO = 0.35
local COOLDOWN_CICLO_FOME = 0.4

local TECLAS_SLOTS = {
	[1] = Enum.KeyCode.One,
	[2] = Enum.KeyCode.Two,
	[3] = Enum.KeyCode.Three,
	[4] = Enum.KeyCode.Four,
	[5] = Enum.KeyCode.Five,
	[6] = Enum.KeyCode.Six,
	[7] = Enum.KeyCode.Seven,
	[8] = Enum.KeyCode.Eight,
	[9] = Enum.KeyCode.Nine,
	[10] = Enum.KeyCode.Zero,
}

local DESTINO_CARRO = CFrame.new(
	400.642181, 5.08551788, 2112.38647,
	1, 0, 0,
	0, 1, 0,
	0, 0, 1
)

local DESTINO_FINAL_CARRO = CFrame.new(
	2947.49194, 4.62394905, 3208.15039,
	0.99988848, -0, -0.0149332955,
	0, 1, -0,
	0.0149332955, 0, 0.99988848
)

local DESTINO_GUARDAR_OK = CFrame.new(
	4114.6958, 4.17500019, 2563.37793,
	1, 0, 0,
	0, 1, 0,
	0, 0, 1
)

local DESTINO_FOME_SEDE = CFrame.new(
	725.552246, 4.41414356, 2950.06055,
	0.00810939074, 0.642788649, 0.766000569,
	0.000231176615, 0.76602459, -0.642811179,
	-0.999967039, 0.00538986921, 0.0060634017
)

local UUID_COCA_PADRAO = "2dc5178c-fc3e-4444-b8d7-89b5c0c06357"
local UUID_PIZZA_PADRAO = "c11df393-5910-49ab-b78d-5449086c07c9"

local MINERIOS_CONFIG = {
	{ chave = "bronze", pastaGui = "Bronze" },
	{ chave = "diamante", pastaGui = "Diamante" },
	{ chave = "ferro", pastaGui = "Ferro" },
	{ chave = "meteorito", pastaGui = "Meteorito" },
	{ chave = "ouro", pastaGui = "Ouro" },
}

local statusBannerRef = nil
local function definirStatusAcao(texto)
	if statusBannerRef and statusBannerRef.Parent then
		statusBannerRef.Text = tostring(texto)
	end
end

local promptsTemporariamenteDesativados = {}
local estadoPromptPedraOriginal = nil

local function restaurarTodosPromptsIsolados(promptDaPedra)
	for prompt, estadoAnterior in pairs(promptsTemporariamenteDesativados) do
		if prompt and prompt.Parent then
			prompt.Enabled = estadoAnterior
		end
	end
	table.clear(promptsTemporariamenteDesativados)

	if promptDaPedra and promptDaPedra.Parent and estadoPromptPedraOriginal then
		promptDaPedra.Enabled = estadoPromptPedraOriginal.Enabled
		promptDaPedra.MaxActivationDistance = estadoPromptPedraOriginal.MaxActivationDistance
		promptDaPedra.Exclusivity = estadoPromptPedraOriginal.Exclusivity
	end
	estadoPromptPedraOriginal = nil
end

local function desativarPromptSeNaoForAlvo(desc, promptFixo)
	if desc and desc:IsA("ProximityPrompt") and desc ~= promptFixo then
		if promptsTemporariamenteDesativados[desc] == nil then
			promptsTemporariamenteDesativados[desc] = desc.Enabled
		end
		desc.Enabled = false
	end
end

local function prepararPromptDaPedra(promptDaPedra)
	restaurarTodosPromptsIsolados(nil)

	local construcoes = workspace:FindFirstChild("Construcoes")
	local minerador = construcoes and construcoes:FindFirstChild("Minerador")
	local pedras = minerador and minerador:FindFirstChild("Pedras")
	if pedras then
		for _, desc in ipairs(pedras:GetDescendants()) do
			desativarPromptSeNaoForAlvo(desc, promptDaPedra)
		end
	end

	if promptDaPedra and promptDaPedra.Parent then
		estadoPromptPedraOriginal = {
			Enabled = promptDaPedra.Enabled,
			MaxActivationDistance = promptDaPedra.MaxActivationDistance,
			Exclusivity = promptDaPedra.Exclusivity,
		}
		promptDaPedra.Enabled = true
		promptDaPedra.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		if promptDaPedra.MaxActivationDistance < 30 then
			promptDaPedra.MaxActivationDistance = 30
		end
	end
end

local function zerarVelocidades(modeloOuChar)
	if not modeloOuChar then
		return
	end
	local hrp = modeloOuChar:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	local seat = modeloOuChar:FindFirstChild("DriveSeat")
	if seat and seat:IsA("BasePart") then
		seat.AssemblyLinearVelocity = Vector3.zero
		seat.AssemblyAngularVelocity = Vector3.zero
	end
end

local function estaSentado(humanoid)
	if not humanoid then
		return false
	end
	return humanoid.Sit or humanoid.SeatPart ~= nil
end

local function forcarSairDoAssento(character, humanoid)
	if humanoid then
		humanoid.Sit = false
		humanoid.Jump = true
	end
	zerarVelocidades(character)
end

local function estaSentadoNoOk(humanoid, carroOk)
	if not humanoid or not carroOk then
		return false
	end
	local seatPart = humanoid.SeatPart
	if not seatPart then
		return false
	end
	return seatPart == carroOk:FindFirstChild("DriveSeat") or seatPart:IsDescendantOf(carroOk)
end

local function estaCaindoOuVoando()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")

	if not character or not humanoid or not rootPart or humanoid.Health <= 0 then
		return false
	end

	if estaSentado(humanoid) then
		return false
	end

	if rootPart.Position.Y < -25 then
		return true
	end

	local estado = humanoid:GetState()
	local caindoEstado = (estado == Enum.HumanoidStateType.Freefall) or (estado == Enum.HumanoidStateType.FallingDown)
	local velY = rootPart.AssemblyLinearVelocity.Y

	if not caindoEstado and math.abs(velY) <= 10 then
		return false
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = false

	local raioChao = workspace:Raycast(rootPart.Position, Vector3.new(0, -12, 0), params)
	return raioChao == nil
end

local function deletarReceberDano()
	local alvo = ReplicatedStorage:FindFirstChild("ReceberDano", true)
	if alvo then
		alvo:Destroy()
	end
end

local function obterParteDoPrompt(prompt)
	if not prompt or not prompt.Parent then
		return nil
	end
	if prompt.Parent:IsA("BasePart") then
		return prompt.Parent
	elseif prompt.Parent:IsA("Attachment") and prompt.Parent.Parent and prompt.Parent.Parent:IsA("BasePart") then
		return prompt.Parent.Parent
	elseif prompt.Parent:IsA("Model") then
		return prompt.Parent.PrimaryPart or prompt.Parent:FindFirstChildWhichIsA("BasePart")
	end
	return prompt:FindFirstAncestorWhichIsA("BasePart")
end

local function ativarPromptRapido(prompt)
	if not prompt or not prompt.Parent then
		return
	end
	prompt.Enabled = true
	prompt.RequiresLineOfSight = false
	if prompt.MaxActivationDistance < 30 then
		prompt.MaxActivationDistance = 30
	end

	if typeof(fireproximityprompt) == "function" then
		fireproximityprompt(prompt)
	end

	prompt:InputHoldBegin()
	task.wait(0.04)
	prompt:InputHoldEnd()
end

local function pressionarTecla(keyCode)
	VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
	task.wait(0.03)
	VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
end

local teclaESeguradaEstado = false
local function definirTeclaSegurada(keyCode, segurando)
	if keyCode == Enum.KeyCode.E then
		if segurando and teclaESeguradaEstado then
			VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
			return
		end
		teclaESeguradaEstado = segurando
	end
	VirtualInputManager:SendKeyEvent(segurando, keyCode, false, game)
end

local function obterValorStatus(instancia)
	if not instancia then
		return nil
	end
	if instancia:IsA("TextLabel") or instancia:IsA("TextBox") or instancia:IsA("TextButton") then
		return tostring(instancia.Text)
	elseif instancia:IsA("ValueBase") then
		return tostring(instancia.Value)
	elseif instancia:IsA("GuiObject") then
		local lbl = instancia:FindFirstChildWhichIsA("TextLabel", true)
		if lbl then
			return tostring(lbl.Text)
		end
	end
	return nil
end

local function converterTextoDinheiroParaNumero(texto)
	if not texto then
		return nil
	end
	local limpo = tostring(texto):gsub("R%$", ""):gsub("%s+", "")
	if limpo == "" then
		return nil
	end
	local apenasDigitos = limpo:gsub("%.", ""):gsub(",", ".")
	local num = tonumber(apenasDigitos)
	if num then
		return num
	end
	local fallback = string.match(limpo:gsub("[^%d]", ""), "%d+")
	return fallback and tonumber(fallback) or nil
end

local function formatarMoedaBR(valor)
	local inteiro = math.floor(math.max(0, valor) + 0.5)
	local formatado = tostring(inteiro)
	while true do
		local novo, k = string.gsub(formatado, "^(-?%d+)(%d%d%d)", "%1.%2")
		formatado = novo
		if k == 0 then
			break
		end
	end
	return "R$ " .. formatado
end

local function lerValoresFomeSede()
	local fomeNum = nil
	local sedeNum = nil
	local alvoPlayer = player:FindFirstChild("EstadoPersonagem") and player or Players:FindFirstChild("Amaury_CR")
	local estado = alvoPlayer and alvoPlayer:FindFirstChild("EstadoPersonagem")
	if estado then
		local lidoFome = obterValorStatus(estado:FindFirstChild("Fome"))
		local lidoSede = obterValorStatus(estado:FindFirstChild("Sede"))
		if lidoFome then
			local nFome = string.match(lidoFome, "[%d%.]+")
			if nFome then
				fomeNum = tonumber(nFome)
			end
		end
		if lidoSede then
			local nSede = string.match(lidoSede, "[%d%.]+")
			if nSede then
				sedeNum = tonumber(nSede)
			end
		end
	end
	return fomeNum, sedeNum
end

local function verificarNecessidadeFomeSede()
	local fome, sede = lerValoresFomeSede()
	local precisaFome = (fome ~= nil and fome <= LIMITE_FOME_SEDE)
	local precisaSede = (sede ~= nil and sede <= LIMITE_FOME_SEDE)
	return precisaSede, precisaFome
end

local function sedeEstaCheia()
	local _, sede = lerValoresFomeSede()
	return sede ~= nil and sede >= META_SACIEDADE_COMPLETA
end

local function fomeEstaCheia()
	local fome, _ = lerValoresFomeSede()
	return fome ~= nil and fome >= META_SACIEDADE_COMPLETA
end

local function ambosBateramCem()
	return fomeEstaCheia() and sedeEstaCheia()
end

local function nomeEhMinerioAlvo(nome)
	local nomeLower = string.lower(tostring(nome or ""))
	for _, cfg in ipairs(MINERIOS_CONFIG) do
		if string.find(nomeLower, cfg.chave, 1, true) then
			return true
		end
	end
	return false
end

local function quantidadeDeInstancia(obj)
	if not obj then
		return 0
	end

	if obj:IsA("ValueBase") and typeof(obj.Value) == "number" then
		return math.max(0, obj.Value)
	end

	for _, sub in ipairs(obj:GetChildren()) do
		if sub:IsA("ValueBase") and typeof(sub.Value) == "number" then
			local subNome = string.lower(sub.Name)
			if string.find(subNome, "quant", 1, true)
				or string.find(subNome, "amount", 1, true)
				or string.find(subNome, "count", 1, true)
				or string.find(subNome, "stack", 1, true)
				or string.find(subNome, "qtd", 1, true) then
				return math.max(0, sub.Value)
			end
		end
	end

	for attrName, attrVal in pairs(obj:GetAttributes()) do
		if typeof(attrVal) == "number" then
			local attrLower = string.lower(attrName)
			if string.find(attrLower, "quant", 1, true)
				or string.find(attrLower, "amount", 1, true)
				or string.find(attrLower, "count", 1, true)
				or string.find(attrLower, "stack", 1, true)
				or string.find(attrLower, "qtd", 1, true) then
				return math.max(0, attrVal)
			end
		end
	end

	return 1
end

local function contarMinerioEspecifico(chaveMinerio)
	local inventario = player:FindFirstChild("Inventario")
	if not inventario then
		return 0
	end

	local total = 0
	for _, child in ipairs(inventario:GetChildren()) do
		if string.find(string.lower(child.Name), chaveMinerio, 1, true) then
			total = total + quantidadeDeInstancia(child)
		end
	end

	return total
end

local function contarTotalMinerios()
	local inventario = player:FindFirstChild("Inventario")
	if not inventario then
		return 0
	end

	local total = 0
	for _, child in ipairs(inventario:GetChildren()) do
		if nomeEhMinerioAlvo(child.Name) then
			total = total + quantidadeDeInstancia(child)
		end
	end

	return total
end

local function atingiuMetaTotal()
	return contarTotalMinerios() >= META_MINERIOS
end

local function itemNaMao(nomeProcurado)
	local character = player.Character
	if not character then
		return false
	end

	local alvoLower = string.lower(tostring(nomeProcurado or ""))
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") then
			if alvoLower == "" or string.find(string.lower(item.Name), alvoLower, 1, true) then
				return true
			end
		end
	end

	return false
end

local function contarItemTotal(nomeProcurado)
	local alvoLower = string.lower(tostring(nomeProcurado or ""))
	if alvoLower == "" then
		return 0
	end

	local total = 0

	local character = player.Character
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item:IsA("Tool") and string.find(string.lower(item.Name), alvoLower, 1, true) then
				total = total + 1
			end
		end
	end

	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and string.find(string.lower(item.Name), alvoLower, 1, true) then
				total = total + 1
			end
		end
	end

	local inventario = player:FindFirstChild("Inventario")
	if inventario then
		for _, item in ipairs(inventario:GetChildren()) do
			if string.find(string.lower(item.Name), alvoLower, 1, true) then
				total = total + quantidadeDeInstancia(item)
			end
		end
	end

	return total
end

local function escanearToolESlot(nomeProcurado)
	local alvoLower = string.lower(tostring(nomeProcurado or ""))
	if alvoLower == "" then
		return nil, nil
	end

	local slotAtual = 1
	local character = player.Character
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item:IsA("Tool") then
				if string.find(string.lower(item.Name), alvoLower, 1, true) then
					return item, (slotAtual <= 10 and slotAtual or nil)
				end
				slotAtual = slotAtual + 1
			end
		end
	end

	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				if string.find(string.lower(item.Name), alvoLower, 1, true) then
					return item, (slotAtual <= 10 and slotAtual or nil)
				end
				slotAtual = slotAtual + 1
			end
		end
	end

	return nil, nil
end

local function acionarSlotItem(nomeProcurado)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool, slotNum = escanearToolESlot(nomeProcurado)
	local nomeUpper = string.upper(tostring(nomeProcurado))

	if tool then
		if slotNum and TECLAS_SLOTS[slotNum] then
			definirStatusAcao(nomeUpper .. " IDENTIFICADO, SLOT " .. tostring(slotNum) .. ", ACIONANDO A TECLA " .. tostring(slotNum))
			if not itemNaMao(nomeProcurado) then
				pressionarTecla(TECLAS_SLOTS[slotNum])
				task.wait(0.08)
			end
		else
			definirStatusAcao(nomeUpper .. " IDENTIFICADO, EQUIPANDO...")
		end

		if humanoid and not itemNaMao(nomeProcurado) then
			humanoid:EquipTool(tool)
		end

		return tool
	end

	return nil
end

local function picaretaNaMao()
	return itemNaMao("picareta")
end

local function jaTemPicareta()
	if picaretaNaMao() then
		return true
	end
	local tool = escanearToolESlot("picareta")
	return tool ~= nil
end

local function garantirPicaretaNaMao()
	if not picaretaNaMao() then
		acionarSlotItem("picareta")
		task.wait(0.1)
	end
	return picaretaNaMao()
end

local function voltarParaOkESentar(ignorarMeta, ignorarFomeSede)
	while ativo do
		if not ignorarMeta and atingiuMetaTotal() then
			return false
		end

		if not ignorarFomeSede then
			local pSede, pFome = verificarNecessidadeFomeSede()
			if pSede or pFome then
				return false
			end
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")

		local carros = workspace:FindFirstChild("CarrosSpawnados")
		local carroOk = carros and carros:FindFirstChild("ok")

		if carroOk and estaSentadoNoOk(humanoid, carroOk) then
			return true
		end

		if estaSentado(humanoid) and humanoid then
			forcarSairDoAssento(character, humanoid)
			task.wait(0.06)
		end

		local body = carroOk and carroOk:FindFirstChild("Body")
		local ppDriveSeat = body and body:FindFirstChild("PPDriveSeat")
		local prompt = ppDriveSeat and ppDriveSeat:FindFirstChild("ProximityPrompt")

		if prompt and prompt:IsA("ProximityPrompt") and rootPart then
			prompt.Enabled = true
			local parteAlvo = obterParteDoPrompt(prompt)
			if parteAlvo then
				zerarVelocidades(character)
				rootPart.CFrame = parteAlvo.CFrame * CFrame.new(0, 2.5, 0)
			end
			ativarPromptRapido(prompt)
		end

		task.wait(0.05)
	end
	return false
end

local function teleportarCarroParaCFrame(carroOk, destinoCFrame, nivelar)
	if not carroOk or not carroOk:IsA("Model") or not destinoCFrame then
		return false
	end

	local driveSeat = carroOk:FindFirstChild("DriveSeat")
	if not driveSeat or not driveSeat:IsA("BasePart") then
		return false
	end

	carroOk.PrimaryPart = driveSeat
	zerarVelocidades(carroOk)
	zerarVelocidades(player.Character)

	local alvoFinal = destinoCFrame
	if nivelar then
		local _, yaw, _ = destinoCFrame:ToOrientation()
		alvoFinal = CFrame.new(destinoCFrame.Position) * CFrame.Angles(0, yaw, 0)
	end

	carroOk:PivotTo(alvoFinal)

	zerarVelocidades(carroOk)
	zerarVelocidades(player.Character)
	return true
end

local function escolherAlvoPedra(pedraAnterior)
	local construcoes = workspace:FindFirstChild("Construcoes")
	local minerador = construcoes and construcoes:FindFirstChild("Minerador")
	local pedras = minerador and minerador:FindFirstChild("Pedras")
	if not pedras then
		return nil
	end

	local candidatas = {}
	for _, desc in ipairs(pedras:GetDescendants()) do
		if desc:IsA("ProximityPrompt") then
			local parent = desc.Parent
			local parte = nil
			if parent and parent:IsA("BasePart") then
				parte = parent
			elseif parent and parent:IsA("Model") then
				parte = parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart")
			elseif parent then
				local ancestral = parent:FindFirstAncestorOfClass("BasePart") or parent:FindFirstAncestorOfClass("Model")
				if ancestral and ancestral:IsA("BasePart") then
					parte = ancestral
				elseif ancestral and ancestral:IsA("Model") then
					parte = ancestral.PrimaryPart or ancestral:FindFirstChildWhichIsA("BasePart")
				end
			end
			if parte and parte.Parent then
				table.insert(candidatas, { parte = parte, prompt = desc })
			end
		end
	end

	local partesFallback = {}
	if #candidatas == 0 then
		for _, obj in ipairs(pedras:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Parent then
				table.insert(partesFallback, { parte = obj, prompt = nil })
			end
		end
	end

	local lista = (#candidatas > 0) and candidatas or partesFallback
	if #lista == 0 then
		return nil
	end

	local filtradas = {}
	for _, item in ipairs(lista) do
		if item.parte ~= pedraAnterior then
			table.insert(filtradas, item)
		end
	end

	local pool = (#filtradas > 0) and filtradas or lista
	local escolhido = pool[math.random(1, #pool)]
	if not escolhido or not escolhido.parte then
		return nil
	end

	return {
		parte = escolhido.parte,
		prompt = escolhido.prompt,
		destinoCFrame = escolhido.parte.CFrame * CFrame.new(5, 2, 0)
	}
end

local function pularDoCarro(partePedra)
	task.wait(0.08)
	for _ = 1, 25 do
		if not ativo then
			break
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")

		if not estaSentado(humanoid) then
			forcarSairDoAssento(character, humanoid)
			if rootPart then
				if partePedra and partePedra.Parent then
					rootPart.CFrame = partePedra.CFrame * CFrame.new(3.5, 1.5, 0)
				end
				zerarVelocidades(character)
			end
			return true
		end

		forcarSairDoAssento(character, humanoid)
		task.wait(0.06)
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	forcarSairDoAssento(character, humanoid)
	return not estaSentado(humanoid)
end

local function segurarEEmPedra(alvoPedra)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if estaSentado(humanoid) then
		if not pularDoCarro(alvoPedra.parte) then
			return "sem_item"
		end
	end

	local promptFixo = alvoPedra.prompt
	local parteFixa = alvoPedra.parte

	prepararPromptDaPedra(promptFixo)

	local connPromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt ~= promptFixo then
			desativarPromptSeNaoForAlvo(prompt, promptFixo)
		end
	end)

	local totalAntesDaPedra = contarTotalMinerios()
	local ganhouNestaPedra = false
	local inventario = player:FindFirstChild("Inventario")
	local connAdded

	if inventario then
		connAdded = inventario.ChildAdded:Connect(function(child)
			if nomeEhMinerioAlvo(child.Name) and contarTotalMinerios() > totalAntesDaPedra then
				ganhouNestaPedra = true
			end
		end)
	end

	if not picaretaNaMao() then
		garantirPicaretaNaMao()
	end

	definirTeclaSegurada(Enum.KeyCode.E, true)
	task.wait(0.12)

	local resultado = "sem_item"
	while ativo do
		local pSede, pFome = verificarNecessidadeFomeSede()
		if pSede or pFome then
			resultado = "fome_sede"
			break
		end

		if estaCaindoOuVoando() then
			resultado = "queda_voo"
			break
		end

		character = player.Character
		humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if estaSentado(humanoid) then
			pularDoCarro(parteFixa)
			if not picaretaNaMao() then
				garantirPicaretaNaMao()
			end
			definirTeclaSegurada(Enum.KeyCode.E, true)
		end

		if not picaretaNaMao() then
			definirTeclaSegurada(Enum.KeyCode.E, false)
			garantirPicaretaNaMao()
			definirTeclaSegurada(Enum.KeyCode.E, true)
		end

		if atingiuMetaTotal() then
			resultado = "meta"
			break
		end

		if ganhouNestaPedra or contarTotalMinerios() > totalAntesDaPedra then
			resultado = "novo_item"
			break
		end

		if (not parteFixa or not parteFixa.Parent) or (promptFixo and not promptFixo.Parent) then
			resultado = "sem_item"
			break
		end

		if promptFixo and not promptFixo.Enabled then
			promptFixo.Enabled = true
		end

		task.wait(0.14)
	end

	if connAdded then connAdded:Disconnect() end
	connPromptShown:Disconnect()

	definirTeclaSegurada(Enum.KeyCode.E, false)
	restaurarTodosPromptsIsolados(promptFixo)

	return resultado
end

local function obterGuiVenderMinerios()
	local playerGui = player:FindFirstChild("PlayerGui")
	local sistemas = playerGui and playerGui:FindFirstChild("Sistemas")
	return sistemas and sistemas:FindFirstChild("VenderMinerios")
end

local function venderMineriosEstaAberta()
	local venderGui = obterGuiVenderMinerios()
	if not venderGui or not venderGui.Parent then
		return false
	end
	if venderGui:IsA("GuiObject") then
		return venderGui.Visible
	elseif venderGui:IsA("LayerCollector") then
		return venderGui.Enabled
	end
	return true
end

local function localizarPromptVenda()
	local construcoes = workspace:FindFirstChild("Construcoes")
	local minerador = construcoes and construcoes:FindFirstChild("Minerador")
	local subMinerador = minerador and minerador:FindFirstChild("Minerador")
	local proximityBlock = subMinerador and subMinerador:FindFirstChild("ProximityBlock")
	local promptDireto = proximityBlock and proximityBlock:FindFirstChild("ProximityPrompt")
	if promptDireto and promptDireto:IsA("ProximityPrompt") then
		return promptDireto
	end

	if subMinerador then
		local pSub = subMinerador:FindFirstChildWhichIsA("ProximityPrompt", true)
		if pSub then
			return pSub
		end
	end

	return nil
end

local function prepararNavegacaoEBotao(guiObj)
	if not guiObj or not guiObj.Parent or not guiObj:IsA("GuiObject") then
		return nil
	end

	local botaoAlvo = guiObj
	if not guiObj:IsA("GuiButton") then
		local subBotao = guiObj:FindFirstChildWhichIsA("GuiButton", true)
		if subBotao then
			botaoAlvo = subBotao
		end
	end

	GuiService.GuiNavigationEnabled = true
	botaoAlvo.Selectable = true
	GuiService.SelectedObject = botaoAlvo
	return botaoAlvo
end

local function dispararCliqueNoBotao(botaoAlvo)
	if not botaoAlvo or not botaoAlvo.Parent then
		return
	end

	GuiService.GuiNavigationEnabled = true
	botaoAlvo.Selectable = true
	GuiService.SelectedObject = botaoAlvo

	if typeof(getconnections) == "function" then
		for _, sinal in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
			local conns = getconnections(botaoAlvo[sinal])
			if type(conns) == "table" then
				for _, conn in ipairs(conns) do
					conn:Fire()
				end
			end
		end
	end

	if typeof(firesignal) == "function" then
		firesignal(botaoAlvo.MouseButton1Click)
		firesignal(botaoAlvo.Activated)
	end

	pressionarTecla(Enum.KeyCode.Return)
	task.wait(0.03)
	pressionarTecla(Enum.KeyCode.ButtonA)
end

local function executarVendaERecomecar()
	restaurarTodosPromptsIsolados(nil)
	GuiService.GuiNavigationEnabled = true
	GuiService.SelectedObject = nil

	if not voltarParaOkESentar(true, true) then
		return false
	end

	task.wait(0.1)
	local carros = workspace:FindFirstChild("CarrosSpawnados")
	local carroOk = carros and carros:FindFirstChild("ok")

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if estaSentadoNoOk(humanoid, carroOk) then
		teleportarCarroParaCFrame(carroOk, DESTINO_FINAL_CARRO, false)
	end
	pularDoCarro(nil)
	task.wait(0.15)

	local tentativasPrompt = 0
	local offsetsAoRedor = {
		Vector3.new(0, 1.5, 2.5),
		Vector3.new(2.5, 1.5, 0),
		Vector3.new(-2.5, 1.5, 0),
		Vector3.new(0, 1.5, -2.5),
		Vector3.new(0, 1.5, 0),
	}

	while ativo and not venderMineriosEstaAberta() do
		tentativasPrompt = tentativasPrompt + 1
		local promptFinal = localizarPromptVenda()

		if tentativasPrompt % 20 == 0 then
			if voltarParaOkESentar(true, true) then
				task.wait(0.1)
				carros = workspace:FindFirstChild("CarrosSpawnados")
				carroOk = carros and carros:FindFirstChild("ok")
				teleportarCarroParaCFrame(carroOk, DESTINO_FINAL_CARRO, false)
				pularDoCarro(nil)
				task.wait(0.15)
			end
			continue
		end

		character = player.Character
		humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")

		if estaSentado(humanoid) then
			pularDoCarro(nil)
			task.wait(0.08)
		end

		if promptFinal and promptFinal:IsA("ProximityPrompt") and rootPart then
			local parteAlvo = obterParteDoPrompt(promptFinal)
			if parteAlvo then
				forcarSairDoAssento(character, humanoid)
				local off = offsetsAoRedor[((tentativasPrompt - 1) % #offsetsAoRedor) + 1]
				rootPart.CFrame = CFrame.new(parteAlvo.Position + off)
			end

			task.wait(0.06)
			ativarPromptRapido(promptFinal)
			pressionarTecla(Enum.KeyCode.E)
		elseif rootPart then
			forcarSairDoAssento(character, humanoid)
			rootPart.CFrame = DESTINO_FINAL_CARRO * CFrame.new(0, 1.5, 0)
		end

		task.wait(0.2)
	end

	if not ativo then
		return false
	end

	task.wait(0.15)
	if not venderMineriosEstaAberta() then
		return false
	end

	for _, cfg in ipairs(MINERIOS_CONFIG) do
		if not ativo then
			break
		end

		local cliquesNoMinerio = 0
		while ativo and venderMineriosEstaAberta() and contarMinerioEspecifico(cfg.chave) > 0 do
			cliquesNoMinerio = cliquesNoMinerio + 1
			if cliquesNoMinerio > 80 then
				break
			end

			local venderGui = obterGuiVenderMinerios()
			local pastaMinerio = venderGui and venderGui:FindFirstChild(cfg.pastaGui)
			local botaoVender = pastaMinerio and pastaMinerio:FindFirstChild("VENDER")
			local botaoAlvo = prepararNavegacaoEBotao(botaoVender)

			if botaoAlvo then
				definirStatusAcao("Vendendo " .. cfg.pastaGui .. " (" .. tostring(contarMinerioEspecifico(cfg.chave)) .. ")...")
				dispararCliqueNoBotao(botaoAlvo)
			else
				break
			end

			local inicioEspera = os.clock()
			local qtdAntesClique = contarMinerioEspecifico(cfg.chave)
			while ativo
				and venderMineriosEstaAberta()
				and contarMinerioEspecifico(cfg.chave) == qtdAntesClique
				and (os.clock() - inicioEspera) < 0.25 do
				task.wait(0.04)
			end
		end
	end

	if not ativo then
		GuiService.SelectedObject = nil
		return false
	end

	task.wait(0.12)
	for _ = 1, 15 do
		if not ativo or not venderMineriosEstaAberta() then
			break
		end
		local venderGui = obterGuiVenderMinerios()
		local botaoFechar = venderGui and venderGui:FindFirstChild("FECHAR")
		local botaoFecharAlvo = prepararNavegacaoEBotao(botaoFechar)
		if botaoFecharAlvo then
			dispararCliqueNoBotao(botaoFecharAlvo)
		end
		task.wait(0.12)
	end

	GuiService.SelectedObject = nil
	return voltarParaOkESentar(true, true)
end

local function obterUuidItemInventario(nomeItem, uuidFallback)
	local inventario = player:FindFirstChild("Inventario")
	if inventario then
		local alvoLower = string.lower(nomeItem)
		for _, child in ipairs(inventario:GetChildren()) do
			if string.find(string.lower(child.Name), alvoLower, 1, true) then
				local attrId = child:GetAttribute("Id") or child:GetAttribute("UUID") or child:GetAttribute("id")
				if typeof(attrId) == "string" and #attrId >= 10 then
					return attrId
				end
				for _, sub in ipairs(child:GetDescendants()) do
					if sub:IsA("StringValue") and #sub.Value >= 10 then
						return sub.Value
					end
				end
			end
		end
	end
	return uuidFallback
end

local function equiparItemRemote(nomeItem, uuidFallback)
	local uuidFinal = obterUuidItemInventario(nomeItem, uuidFallback)
	local invSystem = ReplicatedStorage:FindFirstChild("InventarioSystem")
	local equiparRemote = invSystem and invSystem:FindFirstChild("Equipar")
	if equiparRemote and equiparRemote:IsA("RemoteEvent") then
		equiparRemote:FireServer(nomeItem, "Equipar", uuidFinal)
	end
	task.wait(COOLDOWN_EQUIPAR)
end

local function comerItemRemote(nomeItem)
	local comerRemote = ReplicatedStorage:FindFirstChild("ComerComida")
	if comerRemote and comerRemote:IsA("RemoteEvent") then
		comerRemote:FireServer(nomeItem)
	end
	task.wait(COOLDOWN_CONSUMO)
end

local function comprarUmaUnidadeGarantida(nomeItem)
	if not ativo then
		return
	end

	local qtdAntes = contarItemTotal(nomeItem)
	if qtdAntes >= 1 then
		return
	end

	definirStatusAcao("Comprando 1 " .. nomeItem .. "...")
	local invSystem = ReplicatedStorage:FindFirstChild("InventarioSystem")
	local comprarRemote = invSystem and invSystem:FindFirstChild("Comprar")
	if comprarRemote and comprarRemote:IsA("RemoteEvent") then
		comprarRemote:FireServer(nomeItem)
	end

	local inicio = os.clock()
	while ativo and contarItemTotal(nomeItem) <= qtdAntes and (os.clock() - inicio) < 1.2 do
		task.wait(0.08)
	end
	task.wait(COOLDOWN_COMPRA)
end

local function aguardarUnidadeReduzir(nomeItem, qtdAntes, timeout)
	local limite = timeout or 1.6
	local inicio = os.clock()
	while ativo and contarItemTotal(nomeItem) >= qtdAntes and (os.clock() - inicio) < limite do
		task.wait(0.08)
	end
end

local function acionarSlotEComer(chaveBusca, nomePadraoRemote, uuidFallback)
	if not ativo then
		return
	end

	local qtdAntes = contarItemTotal(chaveBusca)
	if qtdAntes <= 0 then
		return
	end

	local tool = escanearToolESlot(chaveBusca)
	if not tool then
		equiparItemRemote(nomePadraoRemote, uuidFallback)
		if not ativo then return end
	end

	local toolAcionada = acionarSlotItem(chaveBusca)
	if not ativo then
		return
	end

	task.wait(0.5)
	if not ativo then
		return
	end

	local nomeParaComer = (toolAcionada and toolAcionada.Name) or nomePadraoRemote
	definirStatusAcao("Consumindo " .. nomeParaComer .. "...")
	comerItemRemote(nomeParaComer)
	aguardarUnidadeReduzir(chaveBusca, qtdAntes, 1.6)
end

local function consumirTodasUnidadesDe(chaveBusca, nomePadraoRemote, uuidFallback)
	local tentativas = 0
	while ativo and contarItemTotal(chaveBusca) > 0 and tentativas < 10 do
		tentativas = tentativas + 1
		acionarSlotEComer(chaveBusca, nomePadraoRemote, uuidFallback)
		task.wait(0.1)
	end
end

local function executarCicloFomeSede()
	definirTeclaSegurada(Enum.KeyCode.E, false)
	restaurarTodosPromptsIsolados(nil)

	if not executarVendaERecomecar() then
		return false
	end

	if not ativo then
		return false
	end

	if not voltarParaOkESentar(true, true) then
		return false
	end

	task.wait(0.1)
	local carros = workspace:FindFirstChild("CarrosSpawnados")
	local carroOk = carros and carros:FindFirstChild("ok")
	teleportarCarroParaCFrame(carroOk, DESTINO_FOME_SEDE, false)
	pularDoCarro(nil)
	task.wait(0.15)

	while ativo and (not ambosBateramCem() or contarItemTotal("coca") > 0 or contarItemTotal("pizza") > 0) do
		if contarItemTotal("coca") > 0 then
			consumirTodasUnidadesDe("coca", "Coca-Cola", UUID_COCA_PADRAO)
			if not ativo then return false end
		end

		if not sedeEstaCheia() and contarItemTotal("coca") == 0 then
			comprarUmaUnidadeGarantida("Coca-Cola")
			if not ativo then return false end
			consumirTodasUnidadesDe("coca", "Coca-Cola", UUID_COCA_PADRAO)
			if not ativo then return false end
		end

		if contarItemTotal("pizza") > 0 then
			consumirTodasUnidadesDe("pizza", "Pizza", UUID_PIZZA_PADRAO)
			if not ativo then return false end
		end

		if contarItemTotal("coca") == 0 and not fomeEstaCheia() and contarItemTotal("pizza") == 0 then
			comprarUmaUnidadeGarantida("Pizza")
			if not ativo then return false end
			consumirTodasUnidadesDe("pizza", "Pizza", UUID_PIZZA_PADRAO)
			if not ativo then return false end
		end

		if ambosBateramCem() and contarItemTotal("coca") == 0 and contarItemTotal("pizza") == 0 then
			break
		end

		task.wait(COOLDOWN_CICLO_FOME)
	end

	if not ativo then
		return false
	end

	definirStatusAcao("Olá senhor " .. player.DisplayName .. (ehMobile and " [Mobile]" or ""))
	ativo = true
	parandoTudo = false
	GuiService.SelectedObject = nil
	return voltarParaOkESentar(true, true)
end

local function pararTudoETeleportePosto(onStatusChange)
	if parandoTudo then
		return
	end
	parandoTudo = true
	ativo = false

	definirTeclaSegurada(Enum.KeyCode.E, false)
	restaurarTodosPromptsIsolados(nil)
	GuiService.SelectedObject = nil

	if onStatusChange then
		onStatusChange("Indo pro ok...")
	end

	task.spawn(function()
		while parandoTudo and not ativo do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local rootPart = character and character:FindFirstChild("HumanoidRootPart")

			local carros = workspace:FindFirstChild("CarrosSpawnados")
			local carroOk = carros and carros:FindFirstChild("ok")

			if carroOk and estaSentadoNoOk(humanoid, carroOk) then
				task.wait(0.05)
				teleportarCarroParaCFrame(carroOk, DESTINO_GUARDAR_OK, false)
				parandoTudo = false
				if onStatusChange then
					onStatusChange("Concluído (Posto)")
				end
				return
			end

			if estaSentado(humanoid) and humanoid then
				forcarSairDoAssento(character, humanoid)
				task.wait(0.05)
			end

			local body = carroOk and carroOk:FindFirstChild("Body")
			local ppDriveSeat = body and body:FindFirstChild("PPDriveSeat")
			local prompt = ppDriveSeat and ppDriveSeat:FindFirstChild("ProximityPrompt")

			if prompt and prompt:IsA("ProximityPrompt") and rootPart then
				prompt.Enabled = true
				local parteAlvo = obterParteDoPrompt(prompt)
				if parteAlvo then
					zerarVelocidades(character)
					rootPart.CFrame = parteAlvo.CFrame * CFrame.new(0, 2.5, 0)
				end
				ativarPromptRapido(prompt)
			end

			task.wait(0.05)
		end

		parandoTudo = false
	end)
end

local function animar(instancia, props, duracao, estilo, direcao)
	local info = TweenInfo.new(
		duracao or 0.25,
		estilo or Enum.EasingStyle.Quint,
		direcao or Enum.EasingDirection.Out
	)
	local tween = TweenService:Create(instancia, info, props)
	tween:Play()
	return tween
end

local function tornarArrastavel(alvo, alca)
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil

	alca.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = alvo.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	alca.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not dragging or not dragInput or not dragStart or not startPos then
			return
		end
		local delta = dragInput.Position - dragStart
		alvo.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end)
end

local function formatarTempo(segundos)
	local s = math.max(0, math.floor(segundos))
	local horas = math.floor(s / 3600)
	local minutos = math.floor((s % 3600) / 60)
	local seg = s % 60
	return string.format("%02d:%02d:%02d", horas, minutos, seg)
end

local function formatarMinutosSegundos(segundos)
	local s = math.max(0, math.floor(segundos))
	local minutosTotais = math.floor(s / 60)
	local seg = s % 60
	return string.format("%02d:%02d", minutosTotais, seg)
end

local function criarUiModerna(onToggle)
	local existente = CoreGui:FindFirstChild("MineradorPremiumGui")
	if existente then
		existente:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MineradorPremiumGui"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = CoreGui

	local escalaMobile = ehMobile and 0.78 or 1

	local iconeMinimizado = Instance.new("ImageButton")
	iconeMinimizado.Name = "MinimizedIcon"
	iconeMinimizado.Size = UDim2.new(0, 0, 0, 0)
	iconeMinimizado.AnchorPoint = Vector2.new(0.5, 0.5)
	iconeMinimizado.Position = ehMobile and UDim2.new(0.08, 0, 0.42, 0) or UDim2.new(0.06, 0, 0.45, 0)
	iconeMinimizado.BackgroundColor3 = Color3.fromRGB(22, 24, 36)
	iconeMinimizado.Image = ""
	iconeMinimizado.Visible = false
	iconeMinimizado.Active = true
	iconeMinimizado.Parent = screenGui

	local iconeScale = Instance.new("UIScale")
	iconeScale.Scale = escalaMobile
	iconeScale.Parent = iconeMinimizado

	local iconeCorner = Instance.new("UICorner")
	iconeCorner.CornerRadius = UDim.new(1, 0)
	iconeCorner.Parent = iconeMinimizado

	local iconeStroke = Instance.new("UIStroke")
	iconeStroke.Color = Color3.fromRGB(129, 140, 248)
	iconeStroke.Thickness = 2.2
	iconeStroke.Parent = iconeMinimizado

	local avatarMini = Instance.new("ImageLabel")
	avatarMini.Size = UDim2.new(1, -6, 1, -6)
	avatarMini.Position = UDim2.new(0, 3, 0, 3)
	avatarMini.BackgroundTransparency = 1
	avatarMini.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
	avatarMini.Parent = iconeMinimizado

	local avatarMiniCorner = Instance.new("UICorner")
	avatarMiniCorner.CornerRadius = UDim.new(1, 0)
	avatarMiniCorner.Parent = avatarMini

	local badgeStatusMini = Instance.new("Frame")
	badgeStatusMini.Size = UDim2.new(0, 14, 0, 14)
	badgeStatusMini.Position = UDim2.new(1, -14, 1, -14)
	badgeStatusMini.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
	badgeStatusMini.Parent = iconeMinimizado

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(1, 0)
	badgeCorner.Parent = badgeStatusMini

	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Color = Color3.fromRGB(22, 24, 36)
	badgeStroke.Thickness = 2
	badgeStroke.Parent = badgeStatusMini

	local painelSizeNormal = UDim2.new(0, 318, 0, 514)
	local painelPosNormal = ehMobile and UDim2.new(0.02, 0, 0.10, 0) or UDim2.new(0.03, 0, 0.18, 0)

	local painel = Instance.new("Frame")
	painel.Name = "MainPanel"
	painel.Size = painelSizeNormal
	painel.Position = painelPosNormal - UDim2.new(0, 0, 0.04, 0)
	painel.BackgroundColor3 = Color3.fromRGB(15, 17, 26)
	painel.BorderSizePixel = 0
	painel.Active = true
	painel.ClipsDescendants = true
	painel.Parent = screenGui

	local painelScale = Instance.new("UIScale")
	painelScale.Scale = escalaMobile
	painelScale.Parent = painel

	local painelCorner = Instance.new("UICorner")
	painelCorner.CornerRadius = UDim.new(0, 16)
	painelCorner.Parent = painel

	local painelStroke = Instance.new("UIStroke")
	painelStroke.Color = Color3.fromRGB(72, 84, 128)
	painelStroke.Thickness = 1.5
	painelStroke.Parent = painel

	local painelGrad = Instance.new("UIGradient")
	painelGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 30, 46)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(17, 20, 31)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 14, 22)),
	})
	painelGrad.Rotation = 135
	painelGrad.Parent = painel

	local bannerSaudacao = Instance.new("Frame")
	bannerSaudacao.Name = "GreetingBanner"
	bannerSaudacao.Size = UDim2.new(1, -24, 0, 30)
	bannerSaudacao.Position = UDim2.new(0, 12, 0, 10)
	bannerSaudacao.BackgroundColor3 = Color3.fromRGB(30, 35, 56)
	bannerSaudacao.BorderSizePixel = 0
	bannerSaudacao.Parent = painel

	local bannerCorner = Instance.new("UICorner")
	bannerCorner.CornerRadius = UDim.new(0, 8)
	bannerCorner.Parent = bannerSaudacao

	local bannerGrad = Instance.new("UIGradient")
	bannerGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(79, 70, 229)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(37, 99, 235)),
	})
	bannerGrad.Parent = bannerSaudacao

	local saudacaoLbl = Instance.new("TextLabel")
	saudacaoLbl.Name = "GreetingLabel"
	saudacaoLbl.Size = UDim2.new(1, -16, 1, 0)
	saudacaoLbl.Position = UDim2.new(0, 8, 0, 0)
	saudacaoLbl.BackgroundTransparency = 1
	saudacaoLbl.Font = Enum.Font.GothamBold
	saudacaoLbl.TextSize = 11
	saudacaoLbl.TextXAlignment = Enum.TextXAlignment.Left
	saudacaoLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	saudacaoLbl.TextTruncate = Enum.TextTruncate.AtEnd
	saudacaoLbl.Text = "Olá senhor " .. player.DisplayName .. (ehMobile and " [Mobile]" or "")
	saudacaoLbl.Parent = bannerSaudacao
	statusBannerRef = saudacaoLbl

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, -24, 0, 56)
	header.Position = UDim2.new(0, 12, 0, 46)
	header.BackgroundColor3 = Color3.fromRGB(24, 28, 44)
	header.BorderSizePixel = 0
	header.Parent = painel

	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 11)
	headerCorner.Parent = header

	local headerStroke = Instance.new("UIStroke")
	headerStroke.Color = Color3.fromRGB(64, 75, 112)
	headerStroke.Thickness = 1
	headerStroke.Parent = header

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Name = "Avatar"
	avatarImg.Size = UDim2.new(0, 42, 0, 42)
	avatarImg.Position = UDim2.new(0, 7, 0.5, -21)
	avatarImg.BackgroundColor3 = Color3.fromRGB(38, 43, 64)
	avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
	avatarImg.Parent = header

	local avatarCorner = Instance.new("UICorner")
	avatarCorner.CornerRadius = UDim.new(1, 0)
	avatarCorner.Parent = avatarImg

	local avatarStroke = Instance.new("UIStroke")
	avatarStroke.Color = Color3.fromRGB(129, 140, 248)
	avatarStroke.Thickness = 1.6
	avatarStroke.Parent = avatarImg

	local nomeContaLbl = Instance.new("TextLabel")
	nomeContaLbl.Name = "AccountName"
	nomeContaLbl.Size = UDim2.new(1, -92, 0, 20)
	nomeContaLbl.Position = UDim2.new(0, 56, 0, 8)
	nomeContaLbl.BackgroundTransparency = 1
	nomeContaLbl.Font = Enum.Font.GothamBold
	nomeContaLbl.TextSize = 13
	nomeContaLbl.TextXAlignment = Enum.TextXAlignment.Left
	nomeContaLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	nomeContaLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nomeContaLbl.Text = "@" .. player.Name .. " (" .. player.DisplayName .. ")"
	nomeContaLbl.Parent = header

	local tempoLbl = Instance.new("TextLabel")
	tempoLbl.Name = "ElapsedTime"
	tempoLbl.Size = UDim2.new(1, -92, 0, 18)
	tempoLbl.Position = UDim2.new(0, 56, 0, 29)
	tempoLbl.BackgroundTransparency = 1
	tempoLbl.Font = Enum.Font.GothamMedium
	tempoLbl.TextSize = 12
	tempoLbl.TextXAlignment = Enum.TextXAlignment.Left
	tempoLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	tempoLbl.Text = "Tempo ocorrido: 00:00:00"
	tempoLbl.Parent = header

	local btnMinimizar = Instance.new("TextButton")
	btnMinimizar.Name = "MinimizeBtn"
	btnMinimizar.Size = UDim2.new(0, 28, 0, 28)
	btnMinimizar.Position = UDim2.new(1, -36, 0.5, -14)
	btnMinimizar.BackgroundColor3 = Color3.fromRGB(39, 45, 68)
	btnMinimizar.Font = Enum.Font.GothamBold
	btnMinimizar.TextSize = 16
	btnMinimizar.TextColor3 = Color3.fromRGB(226, 232, 240)
	btnMinimizar.Text = "—"
	btnMinimizar.Parent = header

	local btnMinCorner = Instance.new("UICorner")
	btnMinCorner.CornerRadius = UDim.new(0, 7)
	btnMinCorner.Parent = btnMinimizar

	local gridStats = Instance.new("Frame")
	gridStats.Name = "StatsGrid"
	gridStats.Size = UDim2.new(1, -24, 0, 148)
	gridStats.Position = UDim2.new(0, 12, 0, 112)
	gridStats.BackgroundTransparency = 1
	gridStats.Parent = painel

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -5, 0, 69)
	layout.CellPadding = UDim2.new(0, 10, 0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = gridStats

	local function criarCard(titulo, corDestaque, ordem)
		local card = Instance.new("Frame")
		card.Name = titulo .. "Card"
		card.LayoutOrder = ordem
		card.BackgroundColor3 = Color3.fromRGB(23, 27, 42)
		card.BorderSizePixel = 0
		card.Parent = gridStats

		local cCorner = Instance.new("UICorner")
		cCorner.CornerRadius = UDim.new(0, 11)
		cCorner.Parent = card

		local cStroke = Instance.new("UIStroke")
		cStroke.Color = Color3.fromRGB(51, 59, 89)
		cStroke.Thickness = 1
		cStroke.Parent = card

		local barra = Instance.new("Frame")
		barra.Size = UDim2.new(0, 4, 1, -16)
		barra.Position = UDim2.new(0, 8, 0, 8)
		barra.BackgroundColor3 = corDestaque
		barra.BorderSizePixel = 0
		barra.Parent = card

		local barraCorner = Instance.new("UICorner")
		barraCorner.CornerRadius = UDim.new(1, 0)
		barraCorner.Parent = barra

		local lblTitulo = Instance.new("TextLabel")
		lblTitulo.Size = UDim2.new(1, -22, 0, 18)
		lblTitulo.Position = UDim2.new(0, 18, 0, 10)
		lblTitulo.BackgroundTransparency = 1
		lblTitulo.Font = Enum.Font.GothamBold
		lblTitulo.TextSize = 11
		lblTitulo.TextXAlignment = Enum.TextXAlignment.Left
		lblTitulo.TextColor3 = Color3.fromRGB(148, 163, 184)
		lblTitulo.Text = string.upper(titulo)
		lblTitulo.Parent = card

		local lblValor = Instance.new("TextLabel")
		lblValor.Name = "ValueLabel"
		lblValor.Size = UDim2.new(1, -22, 0, 26)
		lblValor.Position = UDim2.new(0, 18, 0, 30)
		lblValor.BackgroundTransparency = 1
		lblValor.Font = Enum.Font.GothamBold
		lblValor.TextSize = 16
		lblValor.TextXAlignment = Enum.TextXAlignment.Left
		lblValor.TextColor3 = Color3.fromRGB(248, 250, 252)
		lblValor.TextTruncate = Enum.TextTruncate.AtEnd
		lblValor.Text = "..."
		lblValor.Parent = card

		return lblValor
	end

	local valDinheiro = criarCard("Dinheiro", Color3.fromRGB(34, 197, 94), 1)
	local valLevel = criarCard("Level", Color3.fromRGB(99, 102, 241), 2)
	local valFome = criarCard("Fome", Color3.fromRGB(245, 158, 11), 3)
	local valSede = criarCard("Sede", Color3.fromRGB(56, 189, 248), 4)

	local cardArrecadado = Instance.new("Frame")
	cardArrecadado.Name = "ArrecadadoCard"
	cardArrecadado.Size = UDim2.new(1, -24, 0, 60)
	cardArrecadado.Position = UDim2.new(0, 12, 0, 270)
	cardArrecadado.BackgroundColor3 = Color3.fromRGB(23, 27, 42)
	cardArrecadado.BorderSizePixel = 0
	cardArrecadado.Parent = painel

	local arrecadadoCorner = Instance.new("UICorner")
	arrecadadoCorner.CornerRadius = UDim.new(0, 11)
	arrecadadoCorner.Parent = cardArrecadado

	local arrecadadoStroke = Instance.new("UIStroke")
	arrecadadoStroke.Color = Color3.fromRGB(51, 59, 89)
	arrecadadoStroke.Thickness = 1
	arrecadadoStroke.Parent = cardArrecadado

	local barraArrecadado = Instance.new("Frame")
	barraArrecadado.Size = UDim2.new(0, 4, 1, -16)
	barraArrecadado.Position = UDim2.new(0, 8, 0, 8)
	barraArrecadado.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
	barraArrecadado.BorderSizePixel = 0
	barraArrecadado.Parent = cardArrecadado

	local barraArrCorner = Instance.new("UICorner")
	barraArrCorner.CornerRadius = UDim.new(1, 0)
	barraArrCorner.Parent = barraArrecadado

	local lblArrecadadoTitulo = Instance.new("TextLabel")
	lblArrecadadoTitulo.Name = "TitleLabel"
	lblArrecadadoTitulo.Size = UDim2.new(1, -24, 0, 18)
	lblArrecadadoTitulo.Position = UDim2.new(0, 18, 0, 7)
	lblArrecadadoTitulo.BackgroundTransparency = 1
	lblArrecadadoTitulo.Font = Enum.Font.GothamBold
	lblArrecadadoTitulo.TextSize = 11
	lblArrecadadoTitulo.TextXAlignment = Enum.TextXAlignment.Left
	lblArrecadadoTitulo.TextColor3 = Color3.fromRGB(148, 163, 184)
	lblArrecadadoTitulo.Text = "ARRECADADO (00:00)"
	lblArrecadadoTitulo.Parent = cardArrecadado

	local lblArrecadadoValor = Instance.new("TextLabel")
	lblArrecadadoValor.Name = "ValueLabel"
	lblArrecadadoValor.Size = UDim2.new(1, -24, 0, 26)
	lblArrecadadoValor.Position = UDim2.new(0, 18, 0, 26)
	lblArrecadadoValor.BackgroundTransparency = 1
	lblArrecadadoValor.Font = Enum.Font.GothamBold
	lblArrecadadoValor.TextSize = 16
	lblArrecadadoValor.TextXAlignment = Enum.TextXAlignment.Left
	lblArrecadadoValor.TextColor3 = Color3.fromRGB(52, 211, 153)
	lblArrecadadoValor.TextTruncate = Enum.TextTruncate.AtEnd
	lblArrecadadoValor.Text = "R$ 0"
	lblArrecadadoValor.Parent = cardArrecadado

	local cardMeta = Instance.new("Frame")
	cardMeta.Name = "MetaMineriosCard"
	cardMeta.Size = UDim2.new(1, -24, 0, 64)
	cardMeta.Position = UDim2.new(0, 12, 0, 340)
	cardMeta.BackgroundColor3 = Color3.fromRGB(23, 27, 42)
	cardMeta.BorderSizePixel = 0
	cardMeta.Parent = painel

	local cardMetaCorner = Instance.new("UICorner")
	cardMetaCorner.CornerRadius = UDim.new(0, 11)
	cardMetaCorner.Parent = cardMeta

	local cardMetaStroke = Instance.new("UIStroke")
	cardMetaStroke.Color = Color3.fromRGB(51, 59, 89)
	cardMetaStroke.Thickness = 1
	cardMetaStroke.Parent = cardMeta

	local lblMetaTitulo = Instance.new("TextLabel")
	lblMetaTitulo.Size = UDim2.new(0.52, 0, 0, 20)
	lblMetaTitulo.Position = UDim2.new(0, 12, 0, 8)
	lblMetaTitulo.BackgroundTransparency = 1
	lblMetaTitulo.Font = Enum.Font.GothamBold
	lblMetaTitulo.TextSize = 11
	lblMetaTitulo.TextXAlignment = Enum.TextXAlignment.Left
	lblMetaTitulo.TextColor3 = Color3.fromRGB(148, 163, 184)
	lblMetaTitulo.Text = "META DE MINÉRIOS"
	lblMetaTitulo.Parent = cardMeta

	local lblMetaValor = Instance.new("TextLabel")
	lblMetaValor.Name = "MetaValorLabel"
	lblMetaValor.Size = UDim2.new(0.48, -12, 0, 20)
	lblMetaValor.Position = UDim2.new(0.52, 0, 0, 8)
	lblMetaValor.BackgroundTransparency = 1
	lblMetaValor.Font = Enum.Font.GothamBold
	lblMetaValor.TextSize = 12
	lblMetaValor.TextXAlignment = Enum.TextXAlignment.Right
	lblMetaValor.TextColor3 = Color3.fromRGB(165, 180, 252)
	lblMetaValor.Text = "0 / " .. tostring(META_MINERIOS) .. " minérios"
	lblMetaValor.Parent = cardMeta

	local sliderTrack = Instance.new("Frame")
	sliderTrack.Name = "SliderTrack"
	sliderTrack.Size = UDim2.new(1, -28, 0, 8)
	sliderTrack.Position = UDim2.new(0, 14, 0, 40)
	sliderTrack.BackgroundColor3 = Color3.fromRGB(39, 45, 68)
	sliderTrack.BorderSizePixel = 0
	sliderTrack.Parent = cardMeta

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = sliderTrack

	local sliderFill = Instance.new("Frame")
	sliderFill.Name = "SliderFill"
	sliderFill.Size = UDim2.new(0, 0, 1, 0)
	sliderFill.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
	sliderFill.BorderSizePixel = 0
	sliderFill.Parent = sliderTrack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = sliderFill

	local fillGrad = Instance.new("UIGradient")
	fillGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(99, 102, 241)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
	})
	fillGrad.Parent = sliderFill

	local sliderKnob = Instance.new("TextButton")
	sliderKnob.Name = "SliderKnob"
	sliderKnob.Size = UDim2.new(0, 20, 0, 20)
	sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	sliderKnob.Position = UDim2.new(0, 0, 0.5, 0)
	sliderKnob.BackgroundColor3 = Color3.fromRGB(248, 250, 252)
	sliderKnob.Text = ""
	sliderKnob.AutoButtonColor = false
	sliderKnob.ZIndex = 3
	sliderKnob.Parent = sliderTrack

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = sliderKnob

	local knobStroke = Instance.new("UIStroke")
	knobStroke.Color = Color3.fromRGB(99, 102, 241)
	knobStroke.Thickness = 2.5
	knobStroke.Parent = sliderKnob

	local sliderHitbox = Instance.new("TextButton")
	sliderHitbox.Name = "SliderHitbox"
	sliderHitbox.Size = UDim2.new(1, 16, 0, 28)
	sliderHitbox.AnchorPoint = Vector2.new(0.5, 0.5)
	sliderHitbox.Position = UDim2.new(0.5, 0, 0.5, 0)
	sliderHitbox.BackgroundTransparency = 1
	sliderHitbox.Text = ""
	sliderHitbox.ZIndex = 2
	sliderHitbox.Parent = sliderTrack

	local function atualizarSliderVisual(rapido)
		local alpha = math.clamp((META_MINERIOS - META_MIN) / (META_MAX - META_MIN), 0, 1)
		local dur = rapido and 0.06 or 0.14
		animar(sliderFill, { Size = UDim2.new(alpha, 0, 1, 0) }, dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		animar(sliderKnob, { Position = UDim2.new(alpha, 0, 0.5, 0) }, dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		lblMetaValor.Text = tostring(contarTotalMinerios()) .. " / " .. tostring(META_MINERIOS) .. " minérios"
	end

	local function aplicarPosicaoSlider(posX)
		local trackPos = sliderTrack.AbsolutePosition.X
		local trackWidth = sliderTrack.AbsoluteSize.X
		if trackWidth <= 0 then
			return
		end
		local alpha = math.clamp((posX - trackPos) / trackWidth, 0, 1)
		local novoValor = math.floor(META_MIN + alpha * (META_MAX - META_MIN) + 0.5)
		META_MINERIOS = math.clamp(novoValor, META_MIN, META_MAX)
		atualizarSliderVisual(true)
	end

	local arrastandoSlider = false

	sliderKnob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			arrastandoSlider = true
			animar(sliderKnob, { Size = UDim2.new(0, 24, 0, 24) }, 0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			aplicarPosicaoSlider(input.Position.X)
		end
	end)

	sliderHitbox.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			arrastandoSlider = true
			animar(sliderKnob, { Size = UDim2.new(0, 24, 0, 24) }, 0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			aplicarPosicaoSlider(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if arrastandoSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			aplicarPosicaoSlider(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if arrastandoSlider then
				arrastandoSlider = false
				animar(sliderKnob, { Size = UDim2.new(0, 20, 0, 20) }, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
		end
	end)

	atualizarSliderVisual(false)

	local btnToggle = Instance.new("TextButton")
	btnToggle.Name = "ToggleBtn"
	btnToggle.Size = UDim2.new(1, -24, 0, 40)
	btnToggle.Position = UDim2.new(0, 12, 1, -98)
	btnToggle.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
	btnToggle.Font = Enum.Font.GothamBold
	btnToggle.TextSize = 13
	btnToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnToggle.Text = "ATIVAR AUTO MINERADOR"
	btnToggle.Parent = painel

	local btnToggleCorner = Instance.new("UICorner")
	btnToggleCorner.CornerRadius = UDim.new(0, 11)
	btnToggleCorner.Parent = btnToggle

	local btnPararTudo = Instance.new("TextButton")
	btnPararTudo.Name = "TeleportePostoBtn"
	btnPararTudo.Size = UDim2.new(1, -24, 0, 38)
	btnPararTudo.Position = UDim2.new(0, 12, 1, -50)
	btnPararTudo.BackgroundColor3 = Color3.fromRGB(217, 119, 6)
	btnPararTudo.Font = Enum.Font.GothamBold
	btnPararTudo.TextSize = 13
	btnPararTudo.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnPararTudo.Text = "Teleporte Posto"
	btnPararTudo.Parent = painel

	local btnPararCorner = Instance.new("UICorner")
	btnPararCorner.CornerRadius = UDim.new(0, 11)
	btnPararCorner.Parent = btnPararTudo

	local function atualizarVisual()
		if ativo then
			btnToggle.Text = "DESATIVAR AUTO MINERADOR"
			animar(btnToggle, { BackgroundColor3 = Color3.fromRGB(22, 163, 74) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			animar(badgeStatusMini, { BackgroundColor3 = Color3.fromRGB(34, 197, 94) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			btnPararTudo.Text = "Teleporte Posto"
			animar(btnPararTudo, { BackgroundColor3 = Color3.fromRGB(217, 119, 6) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		else
			btnToggle.Text = "ATIVAR AUTO MINERADOR"
			animar(btnToggle, { BackgroundColor3 = Color3.fromRGB(220, 38, 38) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			animar(badgeStatusMini, { BackgroundColor3 = Color3.fromRGB(239, 68, 68) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end

	local animandoJanela = false

	btnMinimizar.MouseButton1Click:Connect(function()
		if animandoJanela then
			return
		end
		animandoJanela = true
		local posAtual = painel.Position
		local tweenRecolher = animar(
			painel,
			{
				Size = UDim2.new(0, 56, 0, 56),
				Position = posAtual + UDim2.new(0, 0, 0, 20),
			},
			0.34,
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.InOut
		)
		tweenRecolher.Completed:Connect(function()
			painel.Visible = false
			painel.Size = painelSizeNormal
			painel.Position = posAtual
			iconeMinimizado.Position = posAtual + UDim2.new(0, 28, 0, 28)
			iconeMinimizado.Size = UDim2.new(0, 0, 0, 0)
			iconeMinimizado.Visible = true
			local tweenIcone = animar(
				iconeMinimizado,
				{ Size = UDim2.new(0, 58, 0, 58) },
				0.26,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			tweenIcone.Completed:Connect(function()
				animandoJanela = false
			end)
		end)
	end)

	iconeMinimizado.MouseButton1Click:Connect(function()
		if animandoJanela then
			return
		end
		animandoJanela = true
		local posIcone = iconeMinimizado.Position - UDim2.new(0, 28, 0, 28)
		local tweenFecharIcone = animar(
			iconeMinimizado,
			{ Size = UDim2.new(0, 0, 0, 0) },
			0.16,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		tweenFecharIcone.Completed:Connect(function()
			iconeMinimizado.Visible = false
			painel.Size = UDim2.new(0, 56, 0, 56)
			painel.Position = posIcone
			painel.Visible = true
			local tweenAbrir = animar(
				painel,
				{
					Size = painelSizeNormal,
					Position = posIcone,
				},
				0.36,
				Enum.EasingStyle.Quint,
				Enum.EasingDirection.Out
			)
			tweenAbrir.Completed:Connect(function()
				animandoJanela = false
			end)
		end)
	end)

	btnToggle.MouseButton1Click:Connect(function()
		animar(btnToggle, { Size = UDim2.new(1, -28, 0, 37) }, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out).Completed:Connect(function()
			animar(btnToggle, { Size = UDim2.new(1, -24, 0, 40) }, 0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)

		parandoTudo = false
		ativo = not ativo
		if not ativo then
			definirTeclaSegurada(Enum.KeyCode.E, false)
			restaurarTodosPromptsIsolados(nil)
			definirStatusAcao("Olá senhor " .. player.DisplayName .. (ehMobile and " [Mobile]" or ""))
			GuiService.SelectedObject = nil
		end
		atualizarVisual()
		onToggle(ativo)
	end)

	btnPararTudo.MouseButton1Click:Connect(function()
		animar(btnPararTudo, { Size = UDim2.new(1, -28, 0, 35) }, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out).Completed:Connect(function()
			animar(btnPararTudo, { Size = UDim2.new(1, -24, 0, 38) }, 0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)

		pararTudoETeleportePosto(function(textoStatus)
			btnPararTudo.Text = textoStatus
			if string.find(textoStatus, "Concluído", 1, true) then
				animar(btnPararTudo, { BackgroundColor3 = Color3.fromRGB(37, 99, 235) }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			else
				animar(btnPararTudo, { BackgroundColor3 = Color3.fromRGB(217, 119, 6) }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
			atualizarVisual()
		end)
		atualizarVisual()
	end)

	tornarArrastavel(painel, header)
	tornarArrastavel(painel, bannerSaudacao)
	tornarArrastavel(iconeMinimizado, iconeMinimizado)

	painel.Size = UDim2.new(0, 280, 0, 440)
	animar(
		painel,
		{
			Size = painelSizeNormal,
			Position = painelPosNormal,
		},
		0.45,
		Enum.EasingStyle.Quint,
		Enum.EasingDirection.Out
	)

	task.spawn(function()
		local content = Players:GetUserThumbnailAsync(
			player.UserId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size150x150
		)
		if content and content ~= "" then
			avatarImg.Image = content
			avatarMini.Image = content
		end
	end)

	local tempoInicio = os.clock()
	local dinheiroInicial = nil

	task.spawn(function()
		while screenGui.Parent do
			local decorrido = os.clock() - tempoInicio
			tempoLbl.Text = "Tempo ocorrido: " .. formatarTempo(decorrido)

			lblMetaValor.Text = tostring(contarTotalMinerios()) .. " / " .. tostring(META_MINERIOS) .. " minérios"

			local dinheiroTexto = "0"
			local pGui = player:FindFirstChild("PlayerGui")
			local expBar = pGui and pGui:FindFirstChild("ExpBar")
			local moldura = expBar and expBar:FindFirstChild("Moldura")
			local dinheiro = moldura and moldura:FindFirstChild("Dinheiro")
			local valor = dinheiro and dinheiro:FindFirstChild("Valor")
			local lido = obterValorStatus(valor)
			if lido and lido ~= "" then
				dinheiroTexto = lido
			end
			valDinheiro.Text = dinheiroTexto

			local dinheiroAtualNum = converterTextoDinheiroParaNumero(dinheiroTexto)
			if dinheiroAtualNum ~= nil then
				if dinheiroInicial == nil then
					dinheiroInicial = dinheiroAtualNum
				end
				local ganho = math.max(0, dinheiroAtualNum - dinheiroInicial)
				lblArrecadadoTitulo.Text = "ARRECADADO (" .. formatarMinutosSegundos(decorrido) .. ")"
				lblArrecadadoValor.Text = formatarMoedaBR(ganho)
			else
				lblArrecadadoTitulo.Text = "ARRECADADO (" .. formatarMinutosSegundos(decorrido) .. ")"
			end

			local levelTexto = "0"
			local personagem = player:FindFirstChild("Personagem")
			local levelObj = personagem and personagem:FindFirstChild("Level")
			local lidoLevel = obterValorStatus(levelObj)
			if lidoLevel and lidoLevel ~= "" then
				levelTexto = lidoLevel
			end
			valLevel.Text = levelTexto

			local fomeTexto = "0"
			local sedeTexto = "0"
			local alvoPlayer = player:FindFirstChild("EstadoPersonagem") and player or Players:FindFirstChild("Amaury_CR")
			local estado = alvoPlayer and alvoPlayer:FindFirstChild("EstadoPersonagem")
			if estado then
				local lidoFome = obterValorStatus(estado:FindFirstChild("Fome"))
				local lidoSede = obterValorStatus(estado:FindFirstChild("Sede"))
				if lidoFome and lidoFome ~= "" then
					fomeTexto = lidoFome
				end
				if lidoSede and lidoSede ~= "" then
					sedeTexto = lidoSede
				end
			end
			valFome.Text = fomeTexto
			valSede.Text = sedeTexto

			task.wait(0.4)
		end
	end)

	return atualizarVisual
end

local loopMineradorRodando = false

criarUiModerna(function(estadoAtivo)
	if not estadoAtivo or loopMineradorRodando then
		return
	end

	loopMineradorRodando = true
	task.spawn(function()
		deletarReceberDano()

		while ativo do
			local precisaSede, precisaFome = verificarNecessidadeFomeSede()
			if precisaSede or precisaFome then
				local voltouOk = executarCicloFomeSede()
				if not ativo then
					break
				end
				if not voltouOk then
					voltarParaOkESentar(true, true)
				end
				task.wait(0.1)
				continue
			end

			if atingiuMetaTotal() then
				if not executarVendaERecomecar() then
					break
				end
				task.wait(0.08)
				continue
			end

			if not voltarParaOkESentar(false, false) then
				local pSede, pFome = verificarNecessidadeFomeSede()
				if pSede or pFome then
					local voltouOk = executarCicloFomeSede()
					if ativo and not voltouOk then
						voltarParaOkESentar(true, true)
					end
				elseif atingiuMetaTotal() then
					if not executarVendaERecomecar() then
						break
					end
				end
				continue
			end

			task.wait(0.08)
			local carros = workspace:FindFirstChild("CarrosSpawnados")
			local carroOk = carros and carros:FindFirstChild("ok")
			teleportarCarroParaCFrame(carroOk, DESTINO_CARRO, true)
			pularDoCarro(nil)

			if not ativo then
				break
			end

			if not jaTemPicareta() then
				local backpack = player:WaitForChild("Backpack")
				local character = player.Character
				local itemObtido = nil

				local itensAnteriores = {}
				for _, item in ipairs(backpack:GetChildren()) do
					if item:IsA("Tool") then
						itensAnteriores[item] = true
					end
				end
				if character then
					for _, item in ipairs(character:GetChildren()) do
						if item:IsA("Tool") then
							itensAnteriores[item] = true
						end
					end
				end

				local connBackpack = backpack.ChildAdded:Connect(function(child)
					if child:IsA("Tool") and not itensAnteriores[child] then
						itemObtido = child
					end
				end)

				local connChar
				if character then
					connChar = character.ChildAdded:Connect(function(child)
						if child:IsA("Tool") and not itensAnteriores[child] then
							itemObtido = child
						end
					end)
				end

				while ativo and not itemObtido and not jaTemPicareta() do
					local pSede, pFome = verificarNecessidadeFomeSede()
					if pSede or pFome then
						break
					end

					character = player.Character
					local rootPart = character and character:FindFirstChild("HumanoidRootPart")

					local construcoes = workspace:FindFirstChild("Construcoes")
					local minerador = construcoes and construcoes:FindFirstChild("Minerador")
					local pegarPicareta = minerador and minerador:FindFirstChild("PegarPicareta")
					local proximityBlock = pegarPicareta and pegarPicareta:FindFirstChild("ProximityBlock")
					local promptPicareta = proximityBlock and proximityBlock:FindFirstChild("ProximityPrompt")

					if promptPicareta and promptPicareta:IsA("ProximityPrompt") and rootPart then
						local parteAlvo = obterParteDoPrompt(promptPicareta)
						if parteAlvo then
							zerarVelocidades(character)
							rootPart.CFrame = parteAlvo.CFrame * CFrame.new(0, 2.5, 0)
						end
						ativarPromptRapido(promptPicareta)
					end

					task.wait(0.06)
				end

				connBackpack:Disconnect()
				if connChar then
					connChar:Disconnect()
				end

				if not ativo then
					break
				end

				local pSede, pFome = verificarNecessidadeFomeSede()
				if pSede or pFome then
					continue
				end

				task.wait(0.08)
				garantirPicaretaNaMao()
				task.wait(0.1)
			end

			if not voltarParaOkESentar(false, false) then
				local pSede, pFome = verificarNecessidadeFomeSede()
				if pSede or pFome then
					local voltouOk = executarCicloFomeSede()
					if ativo and not voltouOk then
						voltarParaOkESentar(true, true)
					end
				elseif atingiuMetaTotal() then
					if not executarVendaERecomecar() then
						break
					end
				end
				continue
			end

			local ultimaPedra = nil
			while ativo and not atingiuMetaTotal() do
				local pSede, pFome = verificarNecessidadeFomeSede()
				if pSede or pFome then
					break
				end

				task.wait(0.08)
				carros = workspace:FindFirstChild("CarrosSpawnados")
				carroOk = carros and carros:FindFirstChild("ok")
				local alvoPedra = escolherAlvoPedra(ultimaPedra)

				if alvoPedra and alvoPedra.parte and alvoPedra.parte.Parent then
					local character = player.Character
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					if not estaSentadoNoOk(humanoid, carroOk) then
						if not voltarParaOkESentar(false, false) then
							break
						end
					end

					character = player.Character
					humanoid = character and character:FindFirstChildOfClass("Humanoid")
					if estaSentadoNoOk(humanoid, carroOk) and alvoPedra.parte and alvoPedra.parte.Parent then
						ultimaPedra = alvoPedra.parte
						teleportarCarroParaCFrame(carroOk, alvoPedra.destinoCFrame, true)
						if pularDoCarro(alvoPedra.parte) then
							if estaCaindoOuVoando() then
								if not voltarParaOkESentar(false, false) then
									break
								end
								continue
							end

							task.wait(0.1)
							garantirPicaretaNaMao()
							task.wait(0.08)

							local statusPedra = segurarEEmPedra(alvoPedra)

							if statusPedra == "fome_sede" then
								break
							end

							if statusPedra == "meta" or atingiuMetaTotal() then
								break
							end

							if statusPedra == "novo_item" or statusPedra == "queda_voo" then
								if not voltarParaOkESentar(false, false) then
									break
								end
							end
						end
					end
				end

				task.wait(0.08)
			end

			local pSedeFim, pFomeFim = verificarNecessidadeFomeSede()
			if ativo and (pSedeFim or pFomeFim) then
				local voltouOk = executarCicloFomeSede()
				if ativo and not voltouOk then
					voltarParaOkESentar(true, true)
				end
			elseif ativo and atingiuMetaTotal() then
				if not executarVendaERecomecar() then
					break
				end
			end

			task.wait(0.08)
		end

		loopMineradorRodando = false
	end)
end)
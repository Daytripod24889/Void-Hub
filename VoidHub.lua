local RS=game:GetService("ReplicatedStorage")
local pk=RS:FindFirstChild("packages") or RS:FindFirstChild("Packages")
local net=pk and pk:FindFirstChild("Net")
print("NET?", net)
local cast=net and net:FindFirstChild("RF/FishingRod/Cast")
print("CAST?", cast)
if cast then
    local ok,res=pcall(function() return cast:InvokeServer(95,false) end)
    print("CAST RESULT:", ok, res)
end
local shake=net and net:FindFirstChild("RE/LureShake/Shake")
if shake then
    for i=1,10 do pcall(function() shake:FireServer() end) task.wait(0.1) end
    print("SHAKE: 10 disparados")
end

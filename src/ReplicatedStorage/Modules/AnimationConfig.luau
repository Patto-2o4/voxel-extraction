--!strict
-- Gom toan bo AnimationId (R15) ve 1 cho de de thay the bang asset Blender sau nay
local AnimationConfig = {
    Player = {
        Idle = "rbxassetid://0",
        Walk = "rbxassetid://0",
        Run = "rbxassetid://0",
        Jump = "rbxassetid://0",
        MineSwing = "rbxassetid://0",
        Dash = "rbxassetid://0",
        BlockHold = "rbxassetid://0",
        Parry = "rbxassetid://0",
        HitReact = "rbxassetid://0",
        -- Vu khi chinh (theo GDD: Kiem, Thuong, Trong kiem, Cung)
        SwordSlash = "rbxassetid://0",
        SpearThrust = "rbxassetid://0",
        GreatswordHeavy = "rbxassetid://0",
        BowDraw = "rbxassetid://0",
    },
    Zombie = {
        Idle = "rbxassetid://0",
        Walk = "rbxassetid://0",
        AttackClaw = "rbxassetid://0",
        BreakBlock = "rbxassetid://0",
        ThrowRock = "rbxassetid://0", -- Anti-Pillar khi player dung cao >= 3 block
    },
}

return AnimationConfig

    .ifndef SEND_MESSAGE_CUSTOM_INCLUDED
        .definelabel SEND_MESSAGE_CUSTOM_INCLUDED, 1
        .include "lib/SendMessageCustom.asm"
    .endif




    ;.include "lib/IsEntityAlive.asm"
    ;.include "lib/IsEntityAirborne.asm"
    ;.include "lib/IsEntityBurnt.asm"
    ;.include "lib/IsEntityImmobilized.asm"
    ;.include "lib/GetFrontTile.asm"
    ;.include "lib/GetPositionAdjacentTile.asm"
    ;.include "lib/GetEntityAtPosition.asm"
    ;.include "lib/GetEntityDirection.asm"
    ;.include "lib/GetTileTerrainInfo.asm"
    ;.include "lib/GetCurrentSecondaryTerrainType.asm"
    ;.include "lib/GetEntitySecondaryTerrainType.asm"
    ;.include "lib/CanForceMoveToTile.asm"
    ;.include "lib/FindNearestSafeTileDirection.asm"
    ;.include "lib/MoveForwardOneTileAnimation.asm"
    ;.include "lib/MoveForwardOneTile.asm"
    ;.include "lib/PushEntityOneTileAnimation.asm"
    ;.include "lib/AnimatePushCollision.asm"
    ;.include "lib/WaitFrame.asm"
    ;.include "lib/TryTerrainSplash.asm"
    ;.include "lib/DealFixedDamageWithMessage.asm"
    ;.include "lib/DealTargetFractionHPWithMessage.asm"
    ;.include "lib/DealCollisionDamage.asm"
    ;.include "lib/WaterTilePenalty.asm"
    ;.include "lib/LavaTilePenalty.asm"
    ;.include "lib/ChasmTilePenalty.asm"
    ;.include "lib/ApplySecondaryTerrainPenalty.asm"
    ;.include "lib/CheckTileTriggers.asm"
    ;.include "lib/ResolveEntityArrival.asm"
    ;.include "lib/PushEntity.asm"
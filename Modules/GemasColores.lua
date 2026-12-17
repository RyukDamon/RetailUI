-- Color de cada gema por su número en el enlace de la pieza (los de item:pieza:encantamiento:gema:gema:gema:gema).
-- Sacado de los datos del juego (GemProperties y SpellItemEnchantment), así que no hay que esperar al
-- servidor: vale para tu equipo y para el de quien inspecciones. Lo usan las fichas (Fichas.lua).
-- Se puede quitar: el color se deduce entonces de lo que da la gema (PersonajeDetalles.lua).
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Gemas = {}
DF.Gemas = Gemas

-- Azules y moradas en tonos pastel claros para que se lean sobre el fondo oscuro
local COLOR = {
    rojo = 'ff6464', amarillo = 'ffe060', naranja = 'ffad5c', azul = '9ccfff',
    morado = 'd8b0ff', verde = '8ee88e', prisma = 'ffffff',
    -- Las meta, del color de su piedra: las de cielo celestes y las de tierra púrpuras
    metaCeleste = '5fd0e0', metaPurpura = 'b57bea',
}
-- Con brillo de metal: del color de la piedra a casi blanco y vuelta
local METAL = { ['5fd0e0'] = 'f0ffff', ['b57bea'] = 'fbf0ff' }

local LISTAS = {
    rojo = [[
        2686 2690 2691 2692 2693 2725 2726 2727 2728 2729 2730 2754 2894 2896 2911 2912 2922 2924 2943 2944
        2945 2949 2956 2957 2958 2959 2960 2971 3065 3103 3115 3116 3117 3118 3119 3120 3121 3207 3208 3209
        3210 3211 3281 3282 3283 3292 3321 3324 3335 3339 3371 3373 3374 3375 3376 3377 3378 3379 3380 3446
        3447 3448 3449 3450 3451 3452 3453 3518 3519 3520 3521 3522 3523 3524 3525 3644 3646 3647 3648 3649
        3650 3651 3652 3732 3733 3734 3740 3741 3745 3746 3861 3862 3866
    ]],
    amarillo = [[
        2688 2694 2695 2696 2697 2734 2735 2736 2737 2759 2764 2891 2913 2914 2942 2950 2964 2965 2966 2967
        2968 3104 3105 3126 3127 3128 3129 3130 3131 3132 3215 3216 3217 3218 3219 3220 3221 3264 3270 3287
        3336 3340 3381 3382 3383 3384 3385 3386 3458 3459 3460 3461 3462 3463 3526 3527 3528 3529 3530 3531
        3657 3658 3659 3660 3661 3662 3737 3738 3739 3742 3743 3744 3792 3865 3867
    ]],
    naranja = [[
        2705 2742 2752 2753 2755 2756 2760 2761 2915 2916 2946 3046 3050 3052 3053 3055 3056 3057 3061 3062
        3066 3068 3069 3070 3072 3073 3075 3076 3079 3081 3084 3087 3090 3110 3111 3112 3113 3139 3140 3141
        3142 3143 3144 3159 3160 3271 3286 3337 3338 3404 3405 3406 3407 3408 3409 3410 3411 3412 3413 3414
        3415 3416 3417 3418 3419 3420 3421 3422 3423 3424 3426 3477 3478 3479 3480 3481 3482 3483 3484 3485
        3486 3487 3488 3489 3490 3491 3492 3493 3494 3495 3496 3497 3498 3549 3550 3551 3552 3553 3554 3555
        3556 3557 3558 3559 3560 3561 3563 3564 3565 3566 3567 3568 3569 3570 3571 3677 3678 3679 3680 3681
        3682 3683 3684 3685 3686 3687 3688 3689 3690 3691 3692 3693 3694 3695 3696 3697 3767
    ]],
    azul = [[
        2687 2698 2699 2700 2701 2731 2732 2733 2765 2917 2961 2962 2963 3122 3123 3124 3125 3212 3213 3214
        3262 3268 3293 3317 3387 3388 3389 3390 3454 3455 3456 3457 3532 3533 3534 3535 3653 3654 3655 3656
        3735 3736 3747 3863 3864
    ]],
    morado = [[
        2708 2709 2710 2711 2738 2739 2740 2741 3045 3048 3051 3054 3060 3063 3064 3067 3083 3086 3099 3100
        3101 3106 3107 3108 3109 3133 3134 3135 3136 3137 3138 3156 3158 3201 3202 3280 3318 3333 3372 3391
        3392 3393 3394 3395 3396 3397 3398 3399 3400 3401 3402 3403 3464 3465 3466 3467 3468 3469 3470 3471
        3472 3473 3474 3475 3476 3536 3537 3538 3539 3540 3541 3542 3543 3544 3545 3546 3547 3548 3663 3664
        3665 3666 3667 3668 3669 3670 3671 3672 3673 3674 3675
    ]],
    verde = [[
        2706 2707 2743 2744 2757 2758 2762 2763 2897 2898 2899 2921 2923 3047 3049 3058 3059 3071 3074 3077
        3078 3080 3082 3085 3088 3089 3091 3145 3146 3147 3148 3157 3161 3197 3226 3272 3284 3285 3427 3428
        3429 3430 3431 3432 3433 3434 3435 3436 3437 3438 3439 3440 3441 3442 3443 3444 3445 3499 3500 3501
        3502 3503 3504 3505 3506 3507 3508 3509 3510 3511 3512 3513 3514 3515 3516 3517 3572 3573 3574 3575
        3576 3577 3578 3579 3580 3581 3582 3583 3584 3585 3586 3587 3588 3589 3590 3591 3698 3699 3700 3701
        3702 3703 3704 3705 3706 3707 3708 3709 3710 3711 3712 3713 3714 3715 3716
    ]],
    prisma = [[
        2947 2948 3206 3242 3254 3749 3750 3879
    ]],
    metaCeleste = [[
        2689 2703 2704 2827 2828 2829 2830 2969 2970 3155 3162 3261 3275 3334 3621 3622 3623 3624 3625 3632
        3633 3634 3635 3636 3643 3798 3799 3800 3801 3802
    ]],
    metaPurpura = [[
        2831 2832 2833 2834 2835 3154 3163 3274 3626 3627 3628 3631 3637 3638 3639 3640 3641 3642 3803 3804
        3805
    ]],
}
local color = {}
for nombre, lista in pairs(LISTAS) do
    for id in lista:gmatch('%d+') do color[tonumber(id)] = COLOR[nombre] end
end

-- Color (seis cifras) de la gema con ese número, o nil si no se conoce
function Gemas.Color(id) return color[tonumber(id) or 0] end

local function Canales(c) return tonumber(c:sub(1, 2), 16), tonumber(c:sub(3, 4), 16), tonumber(c:sub(5, 6), 16) end

-- Da el brillo a los trozos de texto del color de una meta; lo demás queda igual
function Gemas.Pintar(texto)
    return (texto:gsub('|cff(%x%x%x%x%x%x)(.-)|r', function(base, trozo)
        local brillo = METAL[base]
        if not brillo then return end
        local r1, g1, b1 = Canales(base)
        local r2, g2, b2 = Canales(brillo)
        local letras = {}
        for l in trozo:gmatch('[%z\1-\127\194-\244][\128-\191]*') do letras[#letras + 1] = l end
        for k, l in ipairs(letras) do
            if l ~= ' ' then
                -- El reflejo está a un tercio del texto, como la luz sobre el metal
                local p = #letras > 1 and (k - 1) / (#letras - 1) or 0
                local luz = p < 0.35 and p / 0.35 or (1 - p) / 0.65
                letras[k] = string.format('|cff%02x%02x%02x%s|r', r1 + (r2 - r1) * luz, g1 + (g2 - g1) * luz, b1 + (b2 - b1) * luz, l)
            end
        end
        return table.concat(letras)
    end))
end

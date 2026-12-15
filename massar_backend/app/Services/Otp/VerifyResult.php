<?php

namespace App\Services\Otp;

enum VerifyResult: string
{
    case Ok = 'ok';
    case Invalid = 'invalid';
    case Expired = 'expired';
    case Locked = 'locked';
}

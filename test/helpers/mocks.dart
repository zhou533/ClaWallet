import 'package:mocktail/mocktail.dart';

import 'package:clawallet/src/domain/repositories/wallet_repository.dart';
import 'package:clawallet/src/services/mnemonic_service.dart';

class MockWalletRepository extends Mock implements WalletRepository {}

class MockMnemonicService extends Mock implements MnemonicService {}

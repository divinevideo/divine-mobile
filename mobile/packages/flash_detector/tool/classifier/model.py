import torch, torch.nn as nn
class FlashNet(nn.Module):
    def __init__(self, c=(16, 24, 32, 32)):
        super().__init__()
        a, b, cc, d = c
        self.f = nn.Sequential(
            nn.Conv3d(6, a, 3, stride=(1, 2, 2), padding=1), nn.ReLU(),
            nn.Conv3d(a, b, 3, stride=(1, 2, 2), padding=1), nn.ReLU(),
            nn.Conv3d(b, cc, 3, stride=(2, 2, 2), padding=1), nn.ReLU(),
            nn.Conv3d(cc, d, 3, stride=(2, 2, 2), padding=1), nn.ReLU(),
        )
        self.head = nn.Linear(d * 2, 1)
    def forward(self, x):
        h = self.f(x)
        h = torch.cat([h.mean(dim=(2, 3, 4)), h.amax(dim=(2, 3, 4))], 1)
        return self.head(h).squeeze(1)
